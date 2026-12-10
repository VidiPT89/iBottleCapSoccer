import Foundation

enum GameMode: String, Codable, CaseIterable, Identifiable, Sendable {
    case quick
    case twoPlayers
    case cup
    case league
    case penalties
    case classic
    case puzzles
    case daily
    case training

    var id: String { rawValue }
}

enum RivalLevel: String, Codable, CaseIterable, Identifiable, Sendable {
    case substitute
    case starter
    case star

    var id: String { rawValue }

    /// How many flicks the rival tries in the engine before choosing one.
    var candidates: Int {
        switch self {
        case .substitute: return 10
        case .starter: return 36
        case .star: return 96
        }
    }

    /// Aim error in radians, applied after choosing.
    var aimError: Double {
        switch self {
        case .substitute: return 0.12
        case .starter: return 0.05
        case .star: return 0.016
        }
    }

    /// Relative power error, applied after choosing.
    var powerError: Double {
        switch self {
        case .substitute: return 0.18
        case .starter: return 0.08
        case .star: return 0.03
        }
    }
}

enum MatchFormat: Codable, Equatable, Hashable, Sendable {
    /// First to this many goals.
    case goals(Int)
    /// Two halves of this many minutes.
    case time(minutes: Int)

    static let goalOptions = [1, 3, 5]
    static let minuteOptions = [1, 2, 3]
}

enum ClassicVerdict: Equatable, Sendable {
    case validPass
    case touched
    case missedGap
    case goal
}

enum GameEvent: Equatable, Sendable {
    case physics(PhysicsEvent)
    case flicked(side: Side, id: Int, power: Double)
    case goal(scorer: Side, ownGoal: Bool, speed: Double)
    case turnStarted(Side)
    /// The flicked cap reached the ball, so the same side plays again.
    case extraTouch(Side)
    case turnTimedOut(Side)
    case kickoff(Side)
    case halfTime
    case goldenGoal
    case penaltiesStarted
    case penaltyTaken(shooter: Side, scored: Bool)
    case classic(ClassicVerdict, side: Side)
    case challengeSucceeded
    case challengeFailed
    case finished(winner: Side?)
}

/// Shared surface of every mode, so the pitch, the finger input and the rival can drive any of them.
protocol FlickGame {
    var world: World { get }
    /// The side that may flick now, or nil while pieces move or between phases.
    var activeSide: Side? { get }
    var isFinished: Bool { get }
    func canFlick(_ id: Int) -> Bool
    mutating func flick(_ id: Int, direction: Vec2, power: Double) -> Bool
    mutating func step() -> [GameEvent]
}

extension FlickGame {
    /// Steps until the active side can flick again or the game ends. Used by tests and the rival.
    mutating func runUntilIdle(maxSeconds: Double = 30) -> [GameEvent] {
        var events: [GameEvent] = []
        let limit = Int(maxSeconds * World.stepsPerSecond)
        for _ in 0..<limit {
            events += step()
            if activeSide != nil || isFinished { break }
        }
        return events
    }
}
