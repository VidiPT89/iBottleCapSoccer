import Foundation

/// The oldest form of the game: no ball, three caps each. Every flick has to pass between the
/// side's other two caps without touching anything, and the last one has to end in the goal.
struct ClassicEngine: FlickGame, Sendable {
    enum Phase: Equatable, Sendable {
        case aiming(Side)
        case moving(Side)
        case verdict(ClassicVerdict, next: Side)
        case finished(Side)
    }

    struct Attempt: Equatable, Sendable {
        var capID: Int
        var gateA: Vec2
        var gateB: Vec2
        var passed = false
        var touched = false
        var enteredGoal: GoalOwner?
    }

    static let target = 5
    static let verdictPause = 1.0
    static let maxFlickSeconds = 6.0

    let target: Int
    private(set) var world: World
    private(set) var score = [0, 0]
    private(set) var phase: Phase
    private(set) var attempt: Attempt?
    private var timer = 0.0

    init(surface: Surface, first: Side = .home, target: Int = ClassicEngine.target) {
        self.target = target
        world = World(discs: ClassicEngine.startCaps(.home) + ClassicEngine.startCaps(.away),
                      arena: Arena(capsCanEnterGoals: true), surface: surface)
        phase = .aiming(first)
    }

    /// Starts from given cap positions (ids as in `capIDs`) instead of the opening triangles.
    init(caps: [Disc], surface: Surface, first: Side, target: Int = ClassicEngine.target) {
        self.target = target
        world = World(discs: caps.sorted { $0.id < $1.id }, arena: Arena(capsCanEnterGoals: true), surface: surface)
        phase = .aiming(first)
    }

    static func capIDs(_ side: Side) -> [Int] { side == .home ? [0, 1, 2] : [10, 11, 12] }

    /// A narrow triangle: the rear cap faces the gap between the two in front.
    static func startPositions(_ side: Side) -> [Vec2] {
        let home = [Vec2(0, -41), Vec2(-6.5, -33), Vec2(6.5, -33)]
        return side == .home ? home : home.map { Vec2(-$0.x, -$0.y) }
    }

    static func startCaps(_ side: Side) -> [Disc] {
        zip(capIDs(side), startPositions(side)).map { Disc.cap(id: $0, side: side, at: $1) }
    }

    var activeSide: Side? {
        if case .aiming(let s) = phase { return s }
        return nil
    }

    var isFinished: Bool {
        if case .finished = phase { return true }
        return false
    }

    var winner: Side? {
        if case .finished(let w) = phase { return w }
        return nil
    }

    func score(for side: Side) -> Int { score[side.rawValue] }

    func canFlick(_ id: Int) -> Bool {
        guard case .aiming(let side) = phase else { return false }
        return ClassicEngine.capIDs(side).contains(id)
    }

    /// The two caps a flick of `id` has to pass between.
    func gate(for id: Int) -> (Vec2, Vec2)? {
        guard let side = world.disc(id)?.side else { return nil }
        let others = ClassicEngine.capIDs(side).filter { $0 != id }.compactMap { world.disc($0)?.pos }
        guard others.count == 2 else { return nil }
        return (others[0], others[1])
    }

    mutating func flick(_ id: Int, direction: Vec2, power: Double) -> Bool {
        guard canFlick(id), case .aiming(let side) = phase, let g = gate(for: id) else { return false }
        attempt = Attempt(capID: id, gateA: g.0, gateB: g.1)
        world.flick(id, direction: direction, power: power)
        phase = .moving(side)
        timer = 0
        return true
    }

    mutating func step() -> [GameEvent] {
        var events: [GameEvent] = []
        switch phase {
        case .aiming, .finished:
            break
        case .moving(let side):
            guard var a = attempt, let before = world.disc(a.capID)?.pos else { break }
            timer += World.dt
            if timer >= ClassicEngine.maxFlickSeconds { world.forcedStop = true }
            for e in world.step() {
                events.append(.physics(e))
                switch e {
                case .discHit(let x, let y, _, _) where x == a.capID || y == a.capID:
                    a.touched = true
                case .crossedGoalLine(let id, let goal, _) where id == a.capID && a.enteredGoal == nil:
                    a.enteredGoal = goal
                default:
                    break
                }
            }
            if let after = world.disc(a.capID)?.pos, !a.passed, segmentsIntersect(before, after, a.gateA, a.gateB) {
                a.passed = true
            }
            attempt = a
            if world.isSettled {
                world.forcedStop = false
                resolve(side, a, &events)
            }
        case .verdict(_, let next):
            timer += World.dt
            if timer >= ClassicEngine.verdictPause {
                phase = .aiming(next)
                events.append(.turnStarted(next))
            }
        }
        return events
    }

    private mutating func resolve(_ side: Side, _ a: Attempt, _ events: inout [GameEvent]) {
        let attackedGoal: GoalOwner = side.other
        let verdict: ClassicVerdict
        var next = side.other
        if a.touched {
            verdict = .touched
        } else if a.enteredGoal == attackedGoal && a.passed {
            verdict = .goal
            score[side.rawValue] += 1
        } else if a.passed && a.enteredGoal == nil {
            verdict = .validPass
            next = side
        } else {
            verdict = .missedGap
        }
        if a.enteredGoal != nil || verdict == .goal {
            resetCaps(side)
        }
        // A touched cap may have knocked the other side's caps into a goal mouth; send them home too.
        for s in Side.allCases where ClassicEngine.capIDs(s).contains(where: { id in
            world.disc(id).map { Arena.goal(containing: $0.pos) != nil } ?? false
        }) {
            resetCaps(s)
        }
        attempt = nil
        timer = 0
        events.append(.classic(verdict, side: side))
        if verdict == .goal {
            events.append(.goal(scorer: side, ownGoal: false, speed: 0))
            if score[side.rawValue] >= target {
                phase = .finished(side)
                events.append(.finished(winner: side))
                return
            }
        }
        phase = .verdict(verdict, next: next)
    }

    private mutating func resetCaps(_ side: Side) {
        world.discs.removeAll { $0.side == side }
        world.discs.append(contentsOf: ClassicEngine.startCaps(side))
        world.discs.sort { $0.id < $1.id }
    }
}
