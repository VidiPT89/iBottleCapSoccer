import Foundation

/// A free pitch: your caps and the ball, no rival and no clock.
struct TrainingEngine: FlickGame, Sendable {
    let formation: Formation
    let surface: Surface
    private(set) var world: World
    private(set) var goals = 0
    private(set) var flicks = 0
    private var moving = false
    private var goalTimer: Double?

    init(formation: Formation, surface: Surface) {
        self.formation = formation
        self.surface = surface
        world = TrainingEngine.freshWorld(formation: formation, surface: surface)
    }

    static func freshWorld(formation: Formation, surface: Surface) -> World {
        var discs = Lineup.caps(for: .home, formation: formation)
        discs.append(.ball(id: Lineup.ballID, at: Vec2(0, 6)))
        return World(discs: discs, surface: surface)
    }

    var activeSide: Side? { moving || goalTimer != nil ? nil : .home }
    var isFinished: Bool { false }

    func canFlick(_ id: Int) -> Bool { activeSide != nil && world.disc(id)?.kind == .cap }

    mutating func flick(_ id: Int, direction: Vec2, power: Double) -> Bool {
        guard canFlick(id) else { return false }
        world.flick(id, direction: direction, power: power)
        flicks += 1
        moving = true
        return true
    }

    mutating func reset() {
        world = TrainingEngine.freshWorld(formation: formation, surface: surface)
        moving = false
        goalTimer = nil
    }

    mutating func step() -> [GameEvent] {
        var events: [GameEvent] = []
        if var t = goalTimer {
            t += World.dt
            for e in world.step() { events.append(.physics(e)) }
            if t >= MatchEngine.goalPause {
                goalTimer = nil
                moving = false
                if let i = world.index(of: Lineup.ballID) {
                    world.discs[i].pos = Vec2(0, 6)
                    world.discs[i].vel = .zero
                    world.discs[i].curl = 0
                }
                for i in world.discs.indices { world.discs[i].vel = .zero }
            } else {
                goalTimer = t
            }
            return events
        }
        guard moving else { return [] }
        for e in world.step() {
            events.append(.physics(e))
            if case .crossedGoalLine(let id, let goal, let speed) = e, id == Lineup.ballID {
                goals += goal == .away ? 1 : 0
                events.append(.goal(scorer: goal.other, ownGoal: goal == .home, speed: speed))
                goalTimer = 0
                return events
            }
        }
        if world.isSettled {
            moving = false
            events.append(.turnStarted(.home))
        }
        return events
    }
}
