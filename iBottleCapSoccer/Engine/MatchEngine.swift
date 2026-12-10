import Foundation

struct MatchSettings: Codable, Hashable, Sendable {
    var format: MatchFormat = .goals(3)
    var homeFormation: Formation = .f122
    var awayFormation: Formation = .f122
    var surface: Surface = .schoolyard
    var turnClock = true
    /// The old street rule: when your cap reaches the ball you flick again, up to three touches in a turn.
    var threeTouches = false
    /// League matches may end level; elsewhere a draw goes to a golden goal and then penalties.
    var allowsDraw = false

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = MatchSettings()
        format = c.lenient(.format) ?? d.format
        homeFormation = c.lenient(.homeFormation) ?? d.homeFormation
        awayFormation = c.lenient(.awayFormation) ?? d.awayFormation
        surface = c.lenient(.surface) ?? d.surface
        turnClock = c.lenient(.turnClock) ?? d.turnClock
        threeTouches = c.lenient(.threeTouches) ?? d.threeTouches
        allowsDraw = c.lenient(.allowsDraw) ?? d.allowsDraw
    }
}

/// A match frozen between turns, so it can be resumed after the app closes.
struct MatchSnapshot: Codable, Equatable, Sendable {
    var settings: MatchSettings
    var discs: [Disc]
    var score: [Int]
    var half: Int
    var clock: Double
    var isGoldenGoal: Bool
    var goldenGoalFlicks: Int
    var stats: MatchStats
    var firstKickoff: Side
    var turn: Side
    var touch: Int
}

struct GoalRecord: Codable, Equatable, Sendable {
    var scorer: Side
    var ownGoal: Bool
    var speed: Double
}

struct MatchStats: Codable, Equatable, Sendable {
    var goals: [GoalRecord] = []
    var flicks = [0, 0]

    /// Fastest ball speed of a goal scored by `side` (own goals excluded).
    func bestShot(for side: Side) -> Double {
        goals.filter { $0.scorer == side && !$0.ownGoal }.map(\.speed).max() ?? 0
    }
}

/// A full match with a ball: Quick Match, Two Players and the cup.
struct MatchEngine: FlickGame, Sendable {
    enum Phase: Equatable, Sendable {
        case aiming(Side)
        case moving(Side)
        case goalScored(Side)
        case halfTime
        case penalties
        case finished(Side?)
    }

    static let turnClockSeconds = 15.0
    static let maxTurnSeconds = 6.0
    static let goalPause = 1.9
    static let halfTimePause = 2.4
    static let goldenGoalFlickLimit = 10
    static let maxTouches = 3

    let settings: MatchSettings
    private(set) var field: World
    private(set) var score = [0, 0]
    private(set) var phase: Phase
    private(set) var half = 1
    private(set) var clock: Double
    private(set) var turnClock = MatchEngine.turnClockSeconds
    private(set) var isGoldenGoal = false
    private(set) var goldenGoalFlicks = 0
    private(set) var shootout: PenaltyEngine?
    private(set) var stats = MatchStats()
    private(set) var firstKickoff: Side
    /// Which touch of the turn the active side is on, from 1 to `maxTouches`.
    private(set) var touch = 1
    private var phaseTimer = 0.0
    private var lastFlicker: Side = .home
    private var movingCap: Int?
    private var reachedBall = false

    init(settings: MatchSettings, kickoff: Side = .home) {
        self.settings = settings
        firstKickoff = kickoff
        field = World(discs: Lineup.kickoff(home: settings.homeFormation, away: settings.awayFormation, kickingOff: kickoff),
                      surface: settings.surface)
        phase = .aiming(kickoff)
        if case .time(let minutes) = settings.format {
            clock = Double(minutes) * 60
        } else {
            clock = 0
        }
    }

    /// Starts from a given position instead of a kick-off: used for set pieces and tests.
    init(settings: MatchSettings, discs: [Disc], turn: Side) {
        self.init(settings: settings, kickoff: turn)
        field = World(discs: discs, surface: settings.surface)
    }

    /// Rebuilds a match saved between turns.
    init(snapshot s: MatchSnapshot) {
        self.init(settings: s.settings, kickoff: s.firstKickoff)
        field = World(discs: s.discs, surface: s.settings.surface)
        score = s.score.count == 2 ? s.score.map { max(0, $0) } : [0, 0]
        half = min(max(s.half, 1), 2)
        clock = max(0, s.clock)
        isGoldenGoal = s.isGoldenGoal
        goldenGoalFlicks = max(0, s.goldenGoalFlicks)
        stats = s.stats
        touch = min(max(s.touch, 1), MatchEngine.maxTouches)
        phase = .aiming(s.turn)
    }

    /// The match as it stands, only between turns and never during a shoot-out.
    var snapshot: MatchSnapshot? {
        guard case .aiming(let side) = phase, shootout == nil else { return nil }
        return MatchSnapshot(settings: settings, discs: field.discs, score: score, half: half, clock: clock,
                             isGoldenGoal: isGoldenGoal, goldenGoalFlicks: goldenGoalFlicks, stats: stats,
                             firstKickoff: firstKickoff, turn: side, touch: touch)
    }

    /// Touches left in this turn, counting the one about to be played; nil without the three-touch rule.
    var touchesLeft: Int? {
        settings.threeTouches ? MatchEngine.maxTouches - touch + 1 : nil
    }

    var world: World { shootout?.world ?? field }

    var activeSide: Side? {
        switch phase {
        case .aiming(let s): return s
        case .penalties: return shootout?.activeSide
        default: return nil
        }
    }

    var isFinished: Bool {
        if case .finished = phase { return true }
        return false
    }

    var winner: Side? {
        if case .finished(let w) = phase { return w }
        return nil
    }

    var isTimed: Bool {
        if case .time = settings.format { return true }
        return false
    }

    func score(for side: Side) -> Int { score[side.rawValue] }

    func canFlick(_ id: Int) -> Bool {
        if phase == .penalties { return shootout?.canFlick(id) ?? false }
        guard case .aiming(let side) = phase, let d = field.disc(id) else { return false }
        return d.kind == .cap && d.side == side
    }

    mutating func flick(_ id: Int, direction: Vec2, power: Double) -> Bool {
        if phase == .penalties {
            return shootout?.flick(id, direction: direction, power: power) ?? false
        }
        guard canFlick(id), case .aiming(let side) = phase else { return false }
        field.flick(id, direction: direction, power: power)
        stats.flicks[side.rawValue] += 1
        lastFlicker = side
        movingCap = id
        reachedBall = false
        phase = .moving(side)
        phaseTimer = 0
        return true
    }

    // MARK: Penalty helpers (only during a shoot-out)

    mutating func updateShootout(_ change: (inout PenaltyEngine) -> Void) {
        guard var s = shootout else { return }
        change(&s)
        shootout = s
    }

    // MARK: Stepping

    mutating func step() -> [GameEvent] {
        let dt = World.dt
        var events: [GameEvent] = []
        switch phase {
        case .aiming(let side):
            tickMatchClock(dt)
            if isTimed && !isGoldenGoal && clock <= 0 {
                endOfPeriod(&events)
                return events
            }
            if settings.turnClock {
                turnClock -= dt
                if turnClock <= 0 {
                    events.append(.turnTimedOut(side))
                    startTurn(side.other, &events)
                }
            }

        case .moving(let side):
            tickMatchClock(dt)
            phaseTimer += dt
            if phaseTimer >= MatchEngine.maxTurnSeconds { field.forcedStop = true }
            for e in field.step() {
                events.append(.physics(e))
                if case .discHit(let a, let b, _, _) = e, let cap = movingCap,
                   (a == cap && b == Lineup.ballID) || (b == cap && a == Lineup.ballID) {
                    reachedBall = true
                }
                if case .crossedGoalLine(let id, let goal, let speed) = e, id == Lineup.ballID {
                    let scorer = goal.other
                    score[scorer.rawValue] += 1
                    let own = scorer != side
                    stats.goals.append(GoalRecord(scorer: scorer, ownGoal: own, speed: speed))
                    events.append(.goal(scorer: scorer, ownGoal: own, speed: speed))
                    phase = .goalScored(scorer)
                    phaseTimer = 0
                    return events
                }
            }
            if field.isSettled {
                field.forcedStop = false
                if isGoldenGoal {
                    goldenGoalFlicks += 1
                    if goldenGoalFlicks >= MatchEngine.goldenGoalFlickLimit {
                        startPenalties(&events)
                        return events
                    }
                }
                if isTimed && !isGoldenGoal && clock <= 0 {
                    endOfPeriod(&events)
                } else if settings.threeTouches && reachedBall && touch < MatchEngine.maxTouches {
                    touch += 1
                    phase = .aiming(side)
                    turnClock = MatchEngine.turnClockSeconds
                    events.append(.extraTouch(side))
                } else {
                    startTurn(side.other, &events)
                }
            }

        case .goalScored(let scorer):
            phaseTimer += dt
            for e in field.step() { events.append(.physics(e)) }
            guard phaseTimer >= MatchEngine.goalPause else { break }
            if isGoldenGoal {
                finish(scorer, &events)
            } else if case .goals(let target) = settings.format, score[scorer.rawValue] >= target {
                finish(scorer, &events)
            } else if isTimed && clock <= 0 {
                endOfPeriod(&events)
            } else {
                resetKickoff(scorer.other, &events)
            }

        case .halfTime:
            phaseTimer += dt
            if phaseTimer >= MatchEngine.halfTimePause {
                half = 2
                if case .time(let minutes) = settings.format { clock = Double(minutes) * 60 }
                resetKickoff(firstKickoff.other, &events)
            }

        case .penalties:
            guard var s = shootout else { break }
            events += s.step()
            shootout = s
            if case .finished(let w) = s.stage {
                phase = .finished(w)
                events.append(.finished(winner: w))
            }

        case .finished:
            break
        }
        return events
    }

    private mutating func tickMatchClock(_ dt: Double) {
        guard isTimed, !isGoldenGoal else { return }
        clock = max(0, clock - dt)
    }

    private mutating func startTurn(_ side: Side, _ events: inout [GameEvent]) {
        phase = .aiming(side)
        touch = 1
        turnClock = MatchEngine.turnClockSeconds
        events.append(.turnStarted(side))
    }

    private mutating func resetKickoff(_ side: Side, _ events: inout [GameEvent]) {
        field = World(discs: Lineup.kickoff(home: settings.homeFormation, away: settings.awayFormation, kickingOff: side),
                      surface: settings.surface)
        events.append(.kickoff(side))
        startTurn(side, &events)
    }

    private mutating func endOfPeriod(_ events: inout [GameEvent]) {
        if half == 1 {
            phase = .halfTime
            phaseTimer = 0
            events.append(.halfTime)
        } else if score[0] == score[1] && settings.allowsDraw {
            finish(nil, &events)
        } else if score[0] == score[1] {
            isGoldenGoal = true
            goldenGoalFlicks = 0
            events.append(.goldenGoal)
            resetKickoff(firstKickoff, &events)
        } else {
            finish(score[0] > score[1] ? .home : .away, &events)
        }
    }

    private mutating func startPenalties(_ events: inout [GameEvent]) {
        shootout = PenaltyEngine(surface: settings.surface, first: firstKickoff)
        phase = .penalties
        events.append(.penaltiesStarted)
    }

    private mutating func finish(_ winner: Side?, _ events: inout [GameEvent]) {
        phase = .finished(winner)
        events.append(.finished(winner: winner))
    }
}
