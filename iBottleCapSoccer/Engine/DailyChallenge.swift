import Foundation

/// A calendar day as plain numbers, so seeds never depend on time zones or calendars.
struct DayKey: Codable, Equatable, Hashable, Comparable, Sendable {
    var year: Int
    var month: Int
    var day: Int

    init(year: Int, month: Int, day: Int) {
        self.year = year
        self.month = month
        self.day = day
    }

    init(date: Date, calendar: Calendar = .current) {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        self.init(year: c.year ?? 2000, month: c.month ?? 1, day: c.day ?? 1)
    }

    /// Days since 1970-01-01 in the proleptic Gregorian calendar.
    var ordinal: Int {
        let y = month <= 2 ? year - 1 : year
        let era = (y >= 0 ? y : y - 399) / 400
        let yoe = y - era * 400
        let mp = (month + 9) % 12
        let doy = (153 * mp + 2) / 5 + day - 1
        let doe = yoe * 365 + yoe / 4 - yoe / 100 + doy
        return era * 146_097 + doe - 719_468
    }

    var text: String { String(format: "%04d-%02d-%02d", year, month, day) }

    static func < (a: DayKey, b: DayKey) -> Bool { a.ordinal < b.ordinal }
}

struct ChallengeSpec: Codable, Equatable, Sendable {
    var day: DayKey
    var flicks: Int
    var surface: Surface
    var home: [Vec2]
    var away: [Vec2]
    var ball: Vec2
    /// True when the generated layout was verified to have a one-flick solution.
    var verified: Bool
    /// Index of a fixed challenge; nil for the daily one.
    var puzzle: Int? = nil

    func makeWorld() -> World {
        var discs: [Disc] = []
        for (i, p) in home.enumerated() { discs.append(.cap(id: Lineup.capID(side: .home, index: i), side: .home, at: p)) }
        for (i, p) in away.enumerated() {
            discs.append(.cap(id: Lineup.capID(side: .away, index: i), side: .away, keeper: i == 0, at: p))
        }
        discs.append(.ball(id: Lineup.ballID, at: ball))
        return World(discs: discs, surface: surface)
    }
}

enum DailyChallenge {
    /// The same situation for everyone on the same calendar day.
    static func spec(for day: DayKey) -> ChallengeSpec {
        var rng = SeededRandom(seed: SeededRandom.seed(year: day.year, month: day.month, day: day.day))
        let surface = Surface.allCases[rng.int(Surface.allCases.count)]
        let flicks = 2 + rng.int(2)
        for _ in 0..<24 {
            let candidate = layout(day: day, flicks: flicks, surface: surface, rng: &rng)
            if hasOneFlickSolution(candidate) {
                var spec = candidate
                spec.verified = true
                return spec
            }
        }
        return fallback(day: day, flicks: flicks, surface: surface)
    }

    private static func layout(day: DayKey, flicks: Int, surface: Surface, rng: inout SeededRandom) -> ChallengeSpec {
        let ball = Vec2(rng.range(-18, 18), rng.range(4, 30))
        var placed: [Vec2] = [ball]
        func free(_ p: Vec2, _ minDist: Double) -> Bool {
            placed.allSatisfy { $0.distance(to: p) >= minDist }
        }
        var home: [Vec2] = []
        let homeCount = 2 + rng.int(2)
        var guardCount = 0
        while home.count < homeCount && guardCount < 200 {
            guardCount += 1
            let p = Vec2((ball.x + rng.range(-16, 16)).clamped(-26, 26), ball.y - rng.range(6, 20))
            if free(p, 7.5) {
                home.append(p)
                placed.append(p)
            }
        }
        var away = [Vec2(rng.range(-4, 4), Arena.halfLength - 4.5)]
        placed.append(away[0])
        let defenders = 1 + rng.int(3)
        guardCount = 0
        while away.count < defenders + 1 && guardCount < 200 {
            guardCount += 1
            let p = Vec2(rng.range(-20, 20), rng.range(max(ball.y + 4, 14), 40))
            if free(p, 7.5) {
                away.append(p)
                placed.append(p)
            }
        }
        return ChallengeSpec(day: day, flicks: flicks, surface: surface, home: home, away: away, ball: ball, verified: false)
    }

    /// Searches flicks towards the ball, most promising first, for one that scores straight away.
    static func hasOneFlickSolution(_ spec: ChallengeSpec) -> Bool {
        let base = spec.makeWorld()
        let goal = Vec2(0, Arena.halfLength + 1)
        for i in spec.home.indices {
            let id = Lineup.capID(side: .home, index: i)
            guard let cap = base.disc(id) else { continue }
            let toBall = spec.ball - cap.pos
            let ghost = spec.ball - (goal - spec.ball).normalized * (Disc.capRadius + Disc.ballRadius)
            let ideal = (ghost - cap.pos).angle
            let offsets: [Double] = [0, 0.03, -0.03, 0.06, -0.06, 0.1, -0.1, 0.15, -0.15]
            for off in offsets {
                for power in [0.75, 1.0, 0.55] {
                    var w = base
                    w.flick(id, direction: .fromAngle(ideal + off), power: power)
                    if scores(&w) { return true }
                }
            }
            for k in 0..<16 {
                var w = base
                w.flick(id, direction: toBall.rotated(by: Double(k - 8) * 0.04), power: 1.0)
                if scores(&w) { return true }
            }
        }
        return false
    }

    private static func scores(_ w: inout World) -> Bool {
        for _ in 0..<Int(5 * World.stepsPerSecond) {
            for e in w.step() {
                if case .crossedGoalLine(let id, let goal, _) = e, id == Lineup.ballID {
                    return goal == .away
                }
            }
            if w.isSettled { return false }
        }
        return false
    }

    private static func fallback(day: DayKey, flicks: Int, surface: Surface) -> ChallengeSpec {
        ChallengeSpec(day: day, flicks: flicks, surface: surface,
                      home: [Vec2(0, 14), Vec2(-14, 8)],
                      away: [Vec2(9, Arena.halfLength - 4.5), Vec2(-16, 30)],
                      ball: Vec2(0, 22), verified: true)
    }
}

/// Plays one daily challenge: score within the allowed flicks, against caps that stand still.
struct ChallengeEngine: FlickGame, Sendable {
    enum Phase: Equatable, Sendable {
        case aiming
        case moving
        case succeeded
        case failed
    }

    let spec: ChallengeSpec
    private(set) var world: World
    private(set) var flicksLeft: Int
    private(set) var phase: Phase = .aiming
    private var timer = 0.0
    private var outcome: Phase?

    init(spec: ChallengeSpec) {
        self.spec = spec
        world = spec.makeWorld()
        flicksLeft = spec.flicks
    }

    var activeSide: Side? { phase == .aiming ? .home : nil }
    var isFinished: Bool { phase == .succeeded || phase == .failed }

    func canFlick(_ id: Int) -> Bool {
        phase == .aiming && world.disc(id)?.side == .home
    }

    mutating func flick(_ id: Int, direction: Vec2, power: Double) -> Bool {
        guard canFlick(id) else { return false }
        world.flick(id, direction: direction, power: power)
        flicksLeft -= 1
        phase = .moving
        timer = 0
        return true
    }

    mutating func step() -> [GameEvent] {
        guard phase == .moving else { return [] }
        var events: [GameEvent] = []
        timer += World.dt
        if timer >= MatchEngine.maxTurnSeconds { world.forcedStop = true }
        for e in world.step() {
            events.append(.physics(e))
            if case .crossedGoalLine(let id, let goal, let speed) = e, id == Lineup.ballID, outcome == nil {
                outcome = goal == .away ? .succeeded : .failed
                if goal == .away { events.append(.goal(scorer: .home, ownGoal: false, speed: speed)) }
            }
        }
        if world.isSettled || (outcome != nil && timer > 1.4) {
            world.forcedStop = false
            if let o = outcome {
                phase = o
            } else if flicksLeft == 0 {
                phase = .failed
            } else {
                phase = .aiming
                events.append(.turnStarted(.home))
            }
            if phase == .succeeded { events.append(.challengeSucceeded) }
            if phase == .failed { events.append(.challengeFailed) }
        }
        return events
    }
}
