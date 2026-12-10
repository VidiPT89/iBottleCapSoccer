import XCTest
#if SWIFT_PACKAGE
@testable import BottleCapCore
#else
@testable import iBottleCapSoccer
#endif

final class PhysicsTests: XCTestCase {
    private func run(_ w: inout World, seconds: Double = 8) -> [PhysicsEvent] {
        var events: [PhysicsEvent] = []
        for _ in 0..<Int(seconds * World.stepsPerSecond) {
            events += w.step()
            if w.isSettled { break }
        }
        return events
    }

    func testFlickGoesInTheGivenDirectionWithProportionalSpeed() {
        var w = World(discs: [.cap(id: 0, side: .home, at: .zero)], surface: .schoolDesk)
        w.flick(0, direction: Vec2(1, 1), power: 0.5)
        let v = w.discs[0].vel
        XCTAssertEqual(v.length, World.maxFlickSpeed * 0.5, accuracy: 1e-9)
        XCTAssertEqual(v.normalized.x, v.normalized.y, accuracy: 1e-9)

        var strong = World(discs: [.cap(id: 0, side: .home, at: Vec2(0, -30))], surface: .schoolyard)
        var weak = strong
        strong.flick(0, direction: Vec2(0, 1), power: 0.8)
        weak.flick(0, direction: Vec2(0, 1), power: 0.4)
        _ = run(&strong)
        _ = run(&weak)
        XCTAssertGreaterThan(strong.discs[0].pos.y, weak.discs[0].pos.y)
        XCTAssertGreaterThan(weak.discs[0].pos.y, -30)
        XCTAssertEqual(weak.discs[0].pos.x, 0, accuracy: 1e-9)
    }

    func testPowerIsClamped() {
        var w = World(discs: [.cap(id: 0, side: .home, at: .zero)], surface: .cafeTable)
        w.flick(0, direction: Vec2(0, 1), power: 3)
        XCTAssertEqual(w.discs[0].speed, World.maxFlickSpeed, accuracy: 1e-9)
    }

    func testFrictionDependsOnSurface() {
        func distance(_ s: Surface) -> Double {
            var w = World(discs: [.cap(id: 0, side: .home, at: Vec2(0, -40))], surface: s)
            w.flick(0, direction: Vec2(0, 1), power: 0.35)
            _ = run(&w)
            return w.discs[0].pos.y + 40
        }
        XCTAssertLessThan(distance(.schoolyard), distance(.kitchenTable))
        XCTAssertLessThan(distance(.kitchenTable), distance(.schoolDesk))
        XCTAssertLessThan(distance(.schoolDesk), distance(.cafeTable))
    }

    func testHeadOnCollisionTransfersMomentum() {
        var w = World(discs: [.cap(id: 0, side: .home, at: Vec2(0, -10)), .cap(id: 1, side: .away, at: Vec2(0, 0))],
                      surface: .schoolDesk)
        w.flick(0, direction: Vec2(0, 1), power: 0.5)
        var hit = false
        for _ in 0..<240 {
            if w.step().contains(where: { if case .discHit = $0 { return true } else { return false } }) {
                hit = true
                break
            }
        }
        XCTAssertTrue(hit)
        XCTAssertGreaterThan(w.discs[1].vel.y, w.discs[0].vel.y, "the struck cap moves on faster than the striker")
        XCTAssertGreaterThan(w.discs[1].vel.y, 0)
    }

    func testBallIsLighterAndFliesFasterThanTheCapThatHitsIt() {
        var w = World(discs: [.cap(id: 0, side: .home, at: Vec2(0, -10)), .ball(id: Lineup.ballID, at: .zero)],
                      surface: .schoolDesk)
        w.flick(0, direction: Vec2(0, 1), power: 0.5)
        for _ in 0..<60 { w.step() }
        XCTAssertGreaterThan(w.discs[1].vel.y, World.maxFlickSpeed * 0.3)
        XCTAssertLessThan(w.discs[0].speed, w.discs[1].speed)
    }

    func testBoardsBounceDiscsBack() {
        var w = World(discs: [.cap(id: 0, side: .home, at: Vec2(20, 0))], surface: .kitchenTable)
        w.flick(0, direction: Vec2(1, 0), power: 0.6)
        let events = run(&w)
        XCTAssertTrue(events.contains { if case .boardHit = $0 { return true } else { return false } })
        XCTAssertLessThan(w.discs[0].pos.x, Arena.halfWidth - Disc.capRadius + 1e-6)
        XCTAssertLessThan(w.discs[0].pos.x, 20, "bounced back past its starting point")
    }

    func testPostsDeflect() {
        let post = Vec2(Arena.goalHalfWidth, Arena.halfLength)
        var w = World(discs: [.ball(id: Lineup.ballID, at: post - Vec2(0, 12))], surface: .schoolDesk)
        w.flick(Lineup.ballID, direction: Vec2(0, 1), power: 0.6)
        let events = run(&w)
        XCTAssertTrue(events.contains { if case .postHit = $0 { return true } else { return false } })
    }

    func testNoTunnellingAtFullSpeed() {
        for s in Surface.allCases {
            var w = World(discs: [.cap(id: 0, side: .home, at: Vec2(-20, 0)), .ball(id: Lineup.ballID, at: Vec2(10, -40))],
                          surface: s)
            w.flick(0, direction: Vec2(1, 0.13), power: 1)
            w.flick(Lineup.ballID, direction: Vec2(0.2, -1), power: 1)
            for _ in 0..<Int(6 * World.stepsPerSecond) {
                w.step()
                for d in w.discs {
                    XCTAssertLessThanOrEqual(abs(d.pos.x), Arena.halfWidth - d.radius + 1e-6, "\(s)")
                    let inGoal = abs(d.pos.x) < Arena.goalHalfWidth && d.kind == .ball
                    let limit = inGoal ? Arena.halfLength + Arena.goalDepth : Arena.halfLength
                    XCTAssertLessThanOrEqual(abs(d.pos.y), limit - d.radius + 1e-6, "\(s)")
                }
            }
        }
    }

    func testCapsCannotEnterTheGoalInBallModes() {
        var w = World(discs: [.cap(id: 0, side: .home, at: Vec2(0, 30))], surface: .cafeTable)
        w.flick(0, direction: Vec2(0, 1), power: 1)
        let events = run(&w)
        XCTAssertFalse(events.contains { if case .crossedGoalLine = $0 { return true } else { return false } })
        XCTAssertLessThan(w.discs[0].pos.y, Arena.halfLength)
    }

    func testSimulationIsDeterministic() {
        func play() -> World {
            var w = World(discs: Lineup.kickoff(home: .f131, away: .f113, kickingOff: .home), surface: .kitchenTable)
            w.flick(4, direction: Vec2(0.13, 1), power: 0.93)
            for _ in 0..<900 { w.step() }
            return w
        }
        XCTAssertEqual(play(), play())
    }

    func testForcedStopEndsMovementQuickly() {
        var w = World(discs: [.cap(id: 0, side: .home, at: .zero)], surface: .cafeTable)
        w.flick(0, direction: Vec2(0, 1), power: 1)
        w.step()
        w.forcedStop = true
        var steps = 0
        while !w.isSettled && steps < 240 {
            w.step()
            steps += 1
        }
        XCTAssertTrue(w.isSettled)
        XCTAssertLessThan(steps, 120)
    }
}
