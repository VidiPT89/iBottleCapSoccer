import Observation
import UIKit

/// Visual effects the pitch can play; implemented by the SpriteKit scene.
@MainActor
protocol MatchEffects: AnyObject {
    func sparks(at point: Vec2, strength: Double)
    func dust(at point: Vec2)
    func shake(_ amount: Double)
    func celebrate(goal: GoalOwner, colors: [UInt32])
}

enum GameState: Sendable {
    case match(MatchEngine)
    case penalties(PenaltyEngine)
    case classic(ClassicEngine)
    case challenge(ChallengeEngine)
    case training(TrainingEngine)

    var game: FlickGame {
        switch self {
        case .match(let g): return g
        case .penalties(let g): return g
        case .classic(let g): return g
        case .challenge(let g): return g
        case .training(let g): return g
        }
    }
}

@Observable
@MainActor
final class MatchController {
    let launch: MatchLaunch
    let homeDesign: CapDesign
    let awayDesign: CapDesign
    let homeTeam: Team
    let awayTeam: Team

    private(set) var hud = HUDState()
    private(set) var banner: Banner?
    private(set) var summary: MatchSummary?
    private(set) var isPaused = false
    private(set) var isReplaying = false
    private(set) var replayAvailable = false
    private(set) var rivalThinking = false
    /// Set by the pitch so accessibility elements can sit on top of the caps.
    var layout: PitchLayout?

    @ObservationIgnored private(set) var state: GameState
    @ObservationIgnored private(set) var previousPositions: [Int: Vec2] = [:]
    @ObservationIgnored private(set) var interpolation = 0.0
    @ObservationIgnored private(set) var pullPreview: PullPreview?
    @ObservationIgnored private(set) var replayFrame: [DiscFrame]?
    @ObservationIgnored weak var effects: MatchEffects?
    @ObservationIgnored private let app: AppModel
    @ObservationIgnored private var accumulator = 0.0
    @ObservationIgnored private var slowMotion = 0.0
    @ObservationIgnored private var rng: SeededRandom
    @ObservationIgnored private var rivalPlan: RivalPlan?
    @ObservationIgnored private var rivalTimer = 0.0
    @ObservationIgnored private var rivalTask: Task<Void, Never>?
    @ObservationIgnored private var keeperTimer = 0.0
    @ObservationIgnored private var turnFrames: [[DiscFrame]] = []
    @ObservationIgnored private var replayFrames: [[DiscFrame]] = []
    @ObservationIgnored private var replayCursor = 0.0
    @ObservationIgnored private var recordingAfterGoal = 0
    @ObservationIgnored private var bannerTask: Task<Void, Never>?
    @ObservationIgnored private var finishScheduled = false
    @ObservationIgnored private var finishTask: Task<Void, Never>?
    @ObservationIgnored private var flickCount = 0
    @ObservationIgnored var reduceMotion = false
    /// Aim used by the accessibility actions, per cap: angle in radians and power.
    @ObservationIgnored var accessibleAim: [Int: (angle: Double, power: Double)] = [:]

    static let rivalThinkTime = 0.55
    static let rivalPullTime = 0.6

    init(launch: MatchLaunch, app: AppModel) {
        self.launch = launch
        self.app = app
        rng = SeededRandom(seed: launch.seed)
        homeTeam = Catalog.team(launch.homeTeam)
        awayTeam = Catalog.team(launch.awayTeam)
        homeDesign = app.playerCap
        awayDesign = awayTeam.capDesign
        state = MatchController.makeState(launch, today: app.today)
        if launch.resumed == nil && SavedMatch.canSave(launch.mode) {
            // A new match replaces whatever was left half way.
            app.save.resume = nil
        }
        refreshHUD()
    }

    private static func makeState(_ launch: MatchLaunch, today: DayKey) -> GameState {
        switch launch.mode {
        case .quick, .twoPlayers, .cup, .league:
            if let snapshot = launch.resumed { return .match(MatchEngine(snapshot: snapshot)) }
            return .match(MatchEngine(settings: launch.settings, kickoff: .home))
        case .puzzles:
            let i = min(max(launch.puzzle ?? 0, 0), Puzzles.count - 1)
            return .challenge(ChallengeEngine(spec: Puzzles.all[i]))
        case .penalties:
            return .penalties(PenaltyEngine(surface: launch.settings.surface, first: .home))
        case .classic:
            return .classic(ClassicEngine(surface: launch.settings.surface, first: .home))
        case .daily:
            return .challenge(ChallengeEngine(spec: DailyChallenge.spec(for: today)))
        case .training:
            return .training(TrainingEngine(formation: launch.settings.homeFormation, surface: launch.settings.surface))
        }
    }

    // MARK: Reading the game

    var game: FlickGame { state.game }
    var world: World { game.world }
    var surface: Surface { world.surface }

    var activeSide: Side? { game.activeSide }

    var isHumanTurn: Bool {
        guard let side = activeSide, !isPaused, !isReplaying, summary == nil else { return false }
        return launch.isHuman(side)
    }

    var penalty: PenaltyEngine? {
        switch state {
        case .penalties(let p): return p
        case .match(let m): return m.shootout
        default: return nil
        }
    }

    var canPlaceKeeper: Bool {
        guard isHumanTurn, let p = penalty, case .placingKeeper = p.stage else { return false }
        return true
    }

    /// The two caps a classic flick of `id` has to pass between.
    func classicGate(for id: Int) -> (Vec2, Vec2)? {
        guard case .classic(let c) = state else { return nil }
        return c.gate(for: id)
    }

    func design(for side: Side) -> CapDesign { side == .home ? homeDesign : awayDesign }
    func team(for side: Side) -> Team { side == .home ? homeTeam : awayTeam }

    func name(for side: Side) -> String {
        switch launch.mode {
        case .twoPlayers: return app.t(side == .home ? .player1 : .player2)
        default: return side == .home ? app.t(.you) : awayTeam.name
        }
    }

    func canPlayerFlick(_ id: Int) -> Bool {
        isHumanTurn && !canPlaceKeeper && game.canFlick(id)
    }

    /// Positions to draw this frame: a replay frame, or the world interpolated between steps.
    func renderFrame() -> [DiscFrame] {
        if let replayFrame { return replayFrame }
        let a = interpolation
        return world.discs.map { d in
            let prev = previousPositions[d.id] ?? d.pos
            return DiscFrame(d, pos: prev + (d.pos - prev) * a)
        }
    }

    // MARK: Player actions

    func playerFlick(_ id: Int, direction: Vec2, power: Double) {
        guard canPlayerFlick(id) else { return }
        performFlick(id, direction: direction, power: power)
        app.haptics.snap(power)
    }

    func tensionTick(_ power: Double) {
        app.haptics.tension(power)
    }

    func placeKeeper(x: Double) {
        guard canPlaceKeeper else { return }
        mutatePenalty { $0.placeKeeper(x: x) }
    }

    func confirmKeeper() {
        guard canPlaceKeeper else { return }
        mutatePenalty { $0.confirmKeeper() }
        app.tap()
        refreshHUD()
    }

    func resetTraining() {
        guard case .training(var t) = state else { return }
        t.reset()
        state = .training(t)
        previousPositions = [:]
        app.tap()
        refreshHUD()
    }

    func pause() {
        guard summary == nil, !isPaused else { return }
        isPaused = true
    }

    func resume() {
        isPaused = false
    }

    func restart() {
        rivalTask?.cancel()
        rivalTask = nil
        // A result still on its way belongs to the game being thrown away.
        finishTask?.cancel()
        finishTask = nil
        bannerTask?.cancel()
        var fresh = launch
        fresh.resumed = nil
        state = MatchController.makeState(fresh, today: app.today)
        if SavedMatch.canSave(launch.mode) { app.save.resume = nil }
        summary = nil
        banner = nil
        isPaused = false
        isReplaying = false
        replayAvailable = false
        replayFrame = nil
        rivalPlan = nil
        rivalThinking = false
        pullPreview = nil
        finishScheduled = false
        flickCount = 0
        accumulator = 0
        slowMotion = 0
        rivalTimer = 0
        keeperTimer = 0
        recordingAfterGoal = 0
        previousPositions = [:]
        turnFrames = []
        replayFrames = []
        accessibleAim = [:]
        refreshHUD()
        app.audio.play(.whistle, gain: 0.6)
    }

    func startReplay() {
        guard replayAvailable, !replayFrames.isEmpty, !isReplaying else { return }
        isReplaying = true
        replayCursor = 0
        app.tap()
    }

    func stopReplay() {
        isReplaying = false
        replayFrame = nil
    }

    // MARK: Aim guide

    @ObservationIgnored private var predictionKey: (id: Int, angle: Int, power: Int)?
    @ObservationIgnored private var predictionPieces: [Vec2] = []
    @ObservationIgnored private var predictionCache: FlickPrediction?

    /// The path a flick would take, for the aim guide. Rounded so it is only worked out again
    /// when the aim really moves.
    func prediction(for id: Int, direction: Vec2, power: Double) -> FlickPrediction? {
        guard canPlayerFlick(id), power > 0.02 else { return nil }
        let key = (id: id, angle: Int((direction.angle * 180 / .pi * 2).rounded()), power: Int((power * 60).rounded()))
        let pieces = world.discs.map(\.pos)
        if let k = predictionKey, k == key, pieces == predictionPieces { return predictionCache }
        predictionKey = key
        predictionPieces = pieces
        predictionCache = world.predict(id, direction: .fromAngle(Double(key.angle) / 2 * .pi / 180),
                                        power: Double(key.power) / 60)
        return predictionCache
    }

    // MARK: Accessibility aiming

    func aim(for id: Int) -> (angle: Double, power: Double) {
        if let a = accessibleAim[id] { return a }
        // Without a chosen aim, VoiceOver starts pointing at the ball, or straight up the pitch.
        guard let cap = world.disc(id) else { return (.pi / 2, 0.6) }
        if let ball = world.disc(Lineup.ballID), ball.kind == .ball {
            return ((ball.pos - cap.pos).angle, 0.6)
        }
        return (cap.side == .away ? -.pi / 2 : .pi / 2, 0.6)
    }

    func adjustAim(_ id: Int, angle: Double = 0, power: Double = 0) {
        let current = aim(for: id)
        accessibleAim[id] = (current.angle + angle, (current.power + power).clamped(0.1, 1))
    }

    func accessibleFlick(_ id: Int) {
        let a = aim(for: id)
        playerFlick(id, direction: .fromAngle(a.angle), power: a.power)
    }

    // MARK: Loop

    /// Called by the scene every frame with the real time elapsed.
    func advance(_ realDt: Double) {
        let dt = min(realDt, 1.0 / 20)
        guard !isPaused, summary == nil else { return }
        if isReplaying {
            advanceReplay(dt)
            return
        }
        var scaled = dt
        if slowMotion > 0 {
            slowMotion -= dt
            scaled *= 0.25
        }
        accumulator += scaled
        var steps = 0
        while accumulator >= World.dt && steps < 40 {
            previousPositions = Dictionary(uniqueKeysWithValues: world.discs.map { ($0.id, $0.pos) })
            let events = stepState()
            handle(events)
            recordFrame()
            accumulator -= World.dt
            steps += 1
        }
        interpolation = accumulator / World.dt
        driveRival(dt)
        refreshHUD()
    }

    private func stepState() -> [GameEvent] {
        switch state {
        case .match(var g):
            let e = g.step()
            state = .match(g)
            return e
        case .penalties(var g):
            let e = g.step()
            state = .penalties(g)
            return e
        case .classic(var g):
            let e = g.step()
            state = .classic(g)
            return e
        case .challenge(var g):
            let e = g.step()
            state = .challenge(g)
            return e
        case .training(var g):
            let e = g.step()
            state = .training(g)
            return e
        }
    }

    private func performFlick(_ id: Int, direction: Vec2, power: Double) {
        let side = activeSide
        var ok = false
        switch state {
        case .match(var g):
            ok = g.flick(id, direction: direction, power: power)
            state = .match(g)
        case .penalties(var g):
            ok = g.flick(id, direction: direction, power: power)
            state = .penalties(g)
        case .classic(var g):
            ok = g.flick(id, direction: direction, power: power)
            state = .classic(g)
        case .challenge(var g):
            ok = g.flick(id, direction: direction, power: power)
            state = .challenge(g)
        case .training(var g):
            ok = g.flick(id, direction: direction, power: power)
            state = .training(g)
        }
        guard ok else { return }
        predictionKey = nil
        flickCount += 1
        app.audio.play(.flick, gain: Float(0.4 + power * 0.6))
        replayAvailable = false
        turnFrames = []
        recordingAfterGoal = 0
        accessibleAim[id] = nil
        if let side, !launch.isHuman(side) { pullPreview = nil }
        refreshHUD()
    }

    private func mutatePenalty(_ change: (inout PenaltyEngine) -> Void) {
        switch state {
        case .penalties(var p):
            change(&p)
            state = .penalties(p)
        case .match(var m):
            m.updateShootout(change)
            state = .match(m)
        default:
            break
        }
    }

    // MARK: Rival

    private func driveRival(_ dt: Double) {
        guard let side = activeSide, !launch.isHuman(side), summary == nil else {
            rivalThinking = false
            return
        }
        if let p = penalty, case .placingKeeper = p.stage {
            keeperTimer += dt
            if keeperTimer > 0.9 {
                keeperTimer = 0
                let x = Rival.keeperX(level: launch.level, rng: &rng)
                mutatePenalty {
                    $0.placeKeeper(x: x)
                    $0.confirmKeeper()
                }
                refreshHUD()
            }
            return
        }
        if let plan = rivalPlan {
            rivalTimer += dt
            let pull = rivalTimer - MatchController.rivalThinkTime
            if pull > 0 {
                rivalThinking = false
                let progress = min(1, pull / MatchController.rivalPullTime)
                pullPreview = PullPreview(capID: plan.capID, direction: plan.direction, power: plan.power * progress)
                if pull >= MatchController.rivalPullTime {
                    rivalPlan = nil
                    pullPreview = nil
                    performFlick(plan.capID, direction: plan.direction, power: plan.power)
                }
            }
            return
        }
        guard rivalTask == nil else { return }
        rivalThinking = true
        rivalTimer = 0
        let snapshot = state
        let level = launch.level
        let planSeed = rng.next()
        rivalTask = Task { [weak self] in
            let plan = await Task.detached(priority: .userInitiated) { () -> RivalPlan? in
                var planRng = SeededRandom(seed: planSeed)
                switch snapshot {
                case .match(let m):
                    if let p = m.shootout { return Rival.planPenalty(world: p.world, level: level, rng: &planRng) }
                    return Rival.planMatchFlick(world: m.world, side: side, level: level, rng: &planRng)
                case .penalties(let p):
                    return Rival.planPenalty(world: p.world, level: level, rng: &planRng)
                case .classic(let c):
                    return Rival.planClassicFlick(engine: c, side: side, level: level, rng: &planRng)
                case .challenge, .training:
                    return nil
                }
            }.value
            guard let self, !Task.isCancelled else { return }
            self.rivalTask = nil
            if let plan, self.activeSide == side, self.game.canFlick(plan.capID) {
                self.rivalPlan = plan
            }
        }
    }

    // MARK: Events

    private func handle(_ events: [GameEvent]) {
        for event in events {
            switch event {
            case .physics(let p):
                handlePhysics(p)
            case .flicked:
                break
            case .goal(let scorer, let own, _):
                celebrateGoal(scorer: scorer, own: own)
            case .turnStarted:
                saveForLater()
            case .extraTouch:
                var touch = 2
                if case .match(let m) = state { touch = m.touch }
                show(Banner(title: app.t(.goAgain), subtitle: app.f(.touchOf, touch), style: .success))
                app.haptics.tap()
                saveForLater()
            case .turnTimedOut:
                show(Banner(title: app.t(.outOfTime), style: .warning))
                app.audio.play(.miss)
            case .kickoff:
                app.audio.play(.whistle, gain: 0.45)
            case .halfTime:
                show(Banner(title: app.t(.halfTime), style: .info))
                app.audio.play(.whistle)
            case .goldenGoal:
                show(Banner(title: app.t(.goldenGoal), subtitle: app.t(.goldenGoalHint), style: .info))
                app.audio.play(.whistle)
            case .penaltiesStarted:
                show(Banner(title: app.t(.penaltiesStart), style: .info))
                app.audio.play(.whistle)
            case .penaltyTaken(_, let scored):
                show(Banner(title: app.t(scored ? .penaltyScored : .penaltyMissed), style: scored ? .success : .warning))
                if scored {
                    app.audio.play(.cheer, gain: 0.6)
                    app.haptics.goal()
                } else {
                    app.audio.play(.miss)
                }
            case .classic(let verdict, _):
                switch verdict {
                case .validPass:
                    show(Banner(title: app.t(.classicValid), style: .success))
                case .touched:
                    show(Banner(title: app.t(.classicTouched), style: .warning))
                    app.audio.play(.miss)
                case .missedGap:
                    show(Banner(title: app.t(.classicMissed), style: .warning))
                    app.audio.play(.miss)
                case .goal:
                    break
                }
            case .challengeSucceeded:
                scheduleFinish(winner: .home)
            case .challengeFailed:
                app.haptics.failure()
                scheduleFinish(winner: nil)
            case .finished(let winner):
                app.audio.play(.whistle)
                scheduleFinish(winner: winner)
            }
        }
    }

    private func handlePhysics(_ p: PhysicsEvent) {
        switch p {
        case .discHit(_, _, let speed, let at):
            guard speed > 3 else { return }
            app.audio.clink(speed: speed)
            if speed > 50 { effects?.sparks(at: at, strength: speed) }
            if speed > 40 { app.haptics.impact(speed: speed) }
            if speed > 95 && !reduceMotion { effects?.shake(min(1, speed / 150)) }
        case .boardHit(_, let speed, let at):
            guard speed > 5 else { return }
            app.audio.play(.board, gain: Float(min(1, speed / 80)))
            if surface == .schoolyard && speed > 25 { effects?.dust(at: at) }
        case .postHit(_, let speed, let at):
            guard speed > 4 else { return }
            app.audio.play(.post, gain: Float(min(1, speed / 70)))
            app.haptics.impact(speed: speed)
            effects?.sparks(at: at, strength: speed * 0.7)
        case .crossedGoalLine:
            break
        }
    }

    private func celebrateGoal(scorer: Side, own: Bool) {
        let team = team(for: scorer)
        show(Banner(title: app.t(.goal), subtitle: own ? app.t(.ownGoal) : name(for: scorer), style: .goal))
        app.audio.play(.cheer)
        app.audio.play(.flip, gain: 0.6)
        app.haptics.goal()
        if !reduceMotion {
            slowMotion = 0.5
            effects?.shake(0.6)
        }
        effects?.celebrate(goal: scorer.other, colors: [team.primary, team.secondary])
        recordingAfterGoal = 1
    }

    private func recordFrame() {
        let moving = !world.isSettled
        guard moving || recordingAfterGoal > 0 else { return }
        if turnFrames.count < 1_400 {
            turnFrames.append(world.discs.map { DiscFrame($0) })
        }
        if recordingAfterGoal > 0 {
            recordingAfterGoal += 1
            if recordingAfterGoal > 110 {
                recordingAfterGoal = 0
                // Keep only the last few seconds before the goal for a tight replay.
                replayFrames = Array(turnFrames.suffix(480))
                replayAvailable = !replayFrames.isEmpty && summary == nil
            }
        }
    }

    private func advanceReplay(_ dt: Double) {
        replayCursor += dt * World.stepsPerSecond * 0.5
        let i = Int(replayCursor)
        if i >= replayFrames.count {
            stopReplay()
        } else {
            replayFrame = replayFrames[i]
        }
    }

    private func show(_ b: Banner) {
        banner = b
        bannerTask?.cancel()
        bannerTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(b.style == .goal ? 1.8 : 1.4))
            guard !Task.isCancelled else { return }
            self?.banner = nil
        }
    }

    // MARK: Saving between turns

    /// Keeps the match on the device after every turn, so closing the app never loses it.
    private func saveForLater() {
        guard SavedMatch.canSave(launch.mode), summary == nil, !finishScheduled,
              case .match(let m) = state, let snapshot = m.snapshot else { return }
        app.save.resume = SavedMatch(mode: launch.mode, homeTeam: launch.homeTeam, awayTeam: launch.awayTeam,
                                     level: launch.level, seed: launch.seed, snapshot: snapshot)
    }

    // MARK: HUD

    private func refreshHUD() {
        var h = HUDState()
        h.activeSide = activeSide
        h.flicks = flickCount
        switch state {
        case .match(let m):
            h.homeScore = m.score(for: .home)
            h.awayScore = m.score(for: .away)
            h.goldenGoal = m.isGoldenGoal
            if m.isTimed && !m.isGoldenGoal {
                let total = Int(m.clock.rounded(.up))
                h.clockText = String(format: "%d:%02d", total / 60, total % 60)
                h.halfLabel = "\(m.half)ª"
            }
            if launch.settings.turnClock, case .aiming = m.phase {
                h.turnFraction = (m.turnClock / MatchEngine.turnClockSeconds * 20).rounded() / 20
            }
            if let p = m.shootout {
                h.kicks = p.kicks
                if case .placingKeeper = p.stage { h.placingKeeper = true }
            } else if case .aiming = m.phase {
                h.touchesLeft = m.touchesLeft
            }
        case .penalties(let p):
            h.homeScore = p.goals(for: .home)
            h.awayScore = p.goals(for: .away)
            h.kicks = p.kicks
            if case .placingKeeper = p.stage { h.placingKeeper = true }
        case .classic(let c):
            h.homeScore = c.score(for: .home)
            h.awayScore = c.score(for: .away)
        case .challenge(let c):
            h.flicksLeft = c.flicksLeft
        case .training(let t):
            h.trainingGoals = t.goals
        }
        if h != hud { hud = h }
    }

    // MARK: End of game

    private func scheduleFinish(winner: Side?) {
        guard !finishScheduled else { return }
        finishScheduled = true
        finishTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(1.4))
            guard !Task.isCancelled else { return }
            self?.finish(winner: winner)
        }
    }

    private func finish(winner: Side?) {
        replayAvailable = false
        let mode = launch.mode
        var home = hud.homeScore, away = hud.awayScore
        var subtitle: String?
        var bestShot = 0.0
        var flicks = 0
        if case .match(let m) = state {
            home = m.score(for: .home)
            away = m.score(for: .away)
            bestShot = m.stats.bestShot(for: .home)
            flicks = m.stats.flicks[0]
            if let p = m.shootout {
                subtitle = app.f(.onPenalties, p.goals(for: .home), p.goals(for: .away))
            }
        }
        let playerWon = winner == .home
        let draw = winner == nil && mode == .league
        var newCaps: [String] = []
        var nextLabel: String?
        var stars: Int?
        let title: String
        if SavedMatch.canSave(mode) { app.save.resume = nil }
        switch mode {
        case .puzzles:
            let index = launch.puzzle ?? 0
            title = app.t(playerWon ? .challengeDone : .challengeFailed)
            if playerWon, case .challenge(let c) = state {
                let earned = Puzzles.stars(flicksUsed: c.spec.flicks - c.flicksLeft)
                stars = earned
                subtitle = app.f(.puzzleStarsEarned, earned)
                newCaps = app.recordPuzzle(index, stars: earned)
            }
            if playerWon && index + 1 < Puzzles.count { nextLabel = app.t(.puzzleNext) }
            app.audio.play(playerWon ? .cheer : .miss)
        case .daily:
            title = app.t(playerWon ? .challengeDone : .challengeFailed)
            if playerWon { newCaps = app.recordDaily() }
            app.audio.play(playerWon ? .cheer : .miss)
        case .twoPlayers:
            title = app.f(.winnerIs, name(for: winner ?? .home))
            newCaps = app.record(MatchOutcome(mode: mode, playerGoals: home, rivalGoals: away, playerWon: playerWon,
                                              surface: surface, level: nil, bestShot: bestShot))
        default:
            title = app.t(draw ? .draw : playerWon ? .victory : .defeat)
            newCaps = app.record(MatchOutcome(mode: mode, playerGoals: home, rivalGoals: away, playerWon: playerWon,
                                              surface: surface, level: launch.level, bestShot: bestShot, draw: draw))
            if mode == .cup {
                newCaps += app.recordCupMatch(playerGoals: home, rivalGoals: away)
            }
            if mode == .league {
                newCaps += app.recordLeagueMatch(playerGoals: home, rivalGoals: away)
                if let league = app.save.league {
                    if league.isOver {
                        subtitle = league.playerWon ? app.t(.leagueChampion) : app.f(.leagueFinished, league.playerPosition)
                    } else {
                        nextLabel = app.t(.leagueNextRound)
                    }
                }
            }
        }
        let cupContinues = mode == .cup && playerWon && !(app.save.cup?.isOver ?? true)
        if cupContinues { nextLabel = app.t(.nextRound) }
        summary = MatchSummary(title: title, subtitle: subtitle, homeScore: home, awayScore: away, playerWon: playerWon,
                               bestShotKmh: MatchController.kmh(bestShot), flicks: flicks, newCaps: newCaps,
                               showsNextRound: nextLabel != nil, isDaily: mode == .daily || mode == .puzzles,
                               nextLabel: nextLabel, stars: stars,
                               canPlayAgain: mode != .cup && mode != .league)
    }

    static func kmh(_ speed: Double) -> Int { Int((speed * 0.75).rounded()) }
}
