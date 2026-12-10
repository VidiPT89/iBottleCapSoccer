import Foundation

/// A penalty shoot-out: five kicks each, then sudden death. Every kick is taken at the top goal.
struct PenaltyEngine: FlickGame, Sendable {
    enum Stage: Equatable, Sendable {
        case placingKeeper(defender: Side)
        case aiming(Side)
        case moving(Side)
        case result(Side, scored: Bool)
        case finished(Side)
    }

    static let shooterID = 0
    static let keeperID = 10
    static let regulationKicks = 5
    static let resultPause = 1.6
    static let maxKickSeconds = 4.5
    static let keeperMass = 1.8

    static var keeperLimit: Double { Arena.goalHalfWidth - Arena.postRadius - Disc.capRadius }
    static var keeperY: Double { Arena.halfLength - Disc.capRadius - 0.6 }
    static var spot: Vec2 { Vec2(0, Arena.halfLength - Arena.penaltySpotDistance) }

    let surface: Surface
    private(set) var world: World
    private(set) var kicks: [[Bool]] = [[], []]
    private(set) var shooter: Side
    private(set) var stage: Stage
    private var timer = 0.0
    private var scoredThisKick = false

    init(surface: Surface, first: Side) {
        self.surface = surface
        shooter = first
        world = PenaltyEngine.kickWorld(shooter: first, surface: surface)
        stage = .placingKeeper(defender: first.other)
    }

    static func kickWorld(shooter: Side, surface: Surface) -> World {
        var keeper = Disc.cap(id: keeperID, side: shooter.other, keeper: true, at: Vec2(0, keeperY))
        keeper.mass = keeperMass
        let discs = [
            Disc.cap(id: shooterID, side: shooter, at: spot - Vec2(0, 7.5)),
            Disc.ball(id: Lineup.ballID, at: spot),
            keeper,
        ]
        return World(discs: discs, surface: surface)
    }

    var activeSide: Side? {
        switch stage {
        case .placingKeeper(let defender): return defender
        case .aiming(let s): return s
        default: return nil
        }
    }

    var isFinished: Bool {
        if case .finished = stage { return true }
        return false
    }

    var winner: Side? {
        if case .finished(let w) = stage { return w }
        return nil
    }

    func goals(for side: Side) -> Int { kicks[side.rawValue].filter { $0 }.count }

    var keeperX: Double { world.disc(PenaltyEngine.keeperID)?.pos.x ?? 0 }

    func canFlick(_ id: Int) -> Bool {
        guard case .aiming = stage else { return false }
        return id == PenaltyEngine.shooterID
    }

    mutating func placeKeeper(x: Double) {
        guard case .placingKeeper = stage, let i = world.index(of: PenaltyEngine.keeperID) else { return }
        let limit = PenaltyEngine.keeperLimit
        world.discs[i].pos = Vec2(x.clamped(-limit, limit), PenaltyEngine.keeperY)
    }

    mutating func confirmKeeper() {
        guard case .placingKeeper = stage else { return }
        stage = .aiming(shooter)
    }

    mutating func flick(_ id: Int, direction: Vec2, power: Double) -> Bool {
        guard canFlick(id) else { return false }
        world.flick(id, direction: direction, power: power)
        stage = .moving(shooter)
        timer = 0
        scoredThisKick = false
        return true
    }

    mutating func step() -> [GameEvent] {
        var events: [GameEvent] = []
        switch stage {
        case .placingKeeper, .aiming, .finished:
            break
        case .moving(let side):
            timer += World.dt
            if timer >= PenaltyEngine.maxKickSeconds { world.forcedStop = true }
            for e in world.step() {
                events.append(.physics(e))
                if case .crossedGoalLine(let id, let goal, _) = e, id == Lineup.ballID, goal == .away {
                    scoredThisKick = true
                }
            }
            if world.isSettled || (scoredThisKick && timer > 1.2) {
                kicks[side.rawValue].append(scoredThisKick)
                events.append(.penaltyTaken(shooter: side, scored: scoredThisKick))
                stage = .result(side, scored: scoredThisKick)
                timer = 0
            }
        case .result(let side, _):
            timer += World.dt
            for e in world.step() { events.append(.physics(e)) }
            guard timer >= PenaltyEngine.resultPause else { break }
            if let w = PenaltyEngine.decided(kicks) {
                stage = .finished(w)
            } else {
                shooter = side.other
                world = PenaltyEngine.kickWorld(shooter: shooter, surface: surface)
                stage = .placingKeeper(defender: shooter.other)
            }
        }
        return events
    }

    /// The winner, once the result can no longer change.
    static func decided(_ kicks: [[Bool]]) -> Side? {
        let taken = kicks.map(\.count)
        let goals = kicks.map { $0.filter { $0 }.count }
        let n = regulationKicks
        if taken[0] <= n && taken[1] <= n {
            let left = taken.map { max(0, n - $0) }
            if goals[0] > goals[1] + left[1] { return .home }
            if goals[1] > goals[0] + left[0] { return .away }
            return nil
        }
        if taken[0] == taken[1] && goals[0] != goals[1] {
            return goals[0] > goals[1] ? .home : .away
        }
        return nil
    }
}
