import XCTest
#if SWIFT_PACKAGE
@testable import BottleCapCore
#else
@testable import iBottleCapSoccer
#endif

/// A brute-force search used only to prove every fixed challenge can be solved.
extension Puzzles {
    struct Solution: Equatable, Sendable {
        var capID: Int
        var angle: Double
        var power: Double
    }

    /// Searches every cap, direction and strength for a flick that scores at once.
    /// Directions close to the ball come first, so direct shots are found quickly and banks later.
    static func oneFlickSolution(_ spec: ChallengeSpec, angleSteps: Int = 360) -> Solution? {
        let base = spec.makeWorld()
        let powers = [1.0, 0.85, 0.7, 0.58, 0.48, 0.4]
        for i in spec.home.indices {
            let id = Lineup.capID(side: .home, index: i)
            guard let cap = base.disc(id) else { continue }
            let toBall = (spec.ball - cap.pos).angle
            let angles = (0..<angleSteps).map { Double($0) / Double(angleSteps) * 2 * .pi }
                .sorted { angularDistance($0, toBall) < angularDistance($1, toBall) }
            for a in angles {
                for p in powers {
                    var w = base
                    w.flick(id, direction: .fromAngle(a), power: p)
                    if scores(&w) { return Solution(capID: id, angle: a, power: p) }
                }
            }
        }
        return nil
    }

    private static func angularDistance(_ a: Double, _ b: Double) -> Double {
        let d = abs(a - b).truncatingRemainder(dividingBy: 2 * .pi)
        return min(d, 2 * .pi - d)
    }

    private static func scores(_ w: inout World) -> Bool {
        var forced = false
        for step in 0..<Int(8 * World.stepsPerSecond) {
            if !forced && Double(step) * World.dt >= MatchEngine.maxTurnSeconds {
                w.forcedStop = true
                forced = true
            }
            for e in w.step() {
                if case .crossedGoalLine(let id, let goal, _) = e, id == Lineup.ballID { return goal == .away }
            }
            if w.isSettled { return false }
        }
        return false
    }
}
