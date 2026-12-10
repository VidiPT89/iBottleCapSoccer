import XCTest
#if SWIFT_PACKAGE
@testable import BottleCapCore
#else
@testable import iBottleCapSoccer
#endif

final class MatchTests: XCTestCase {
    private let ballID = Lineup.ballID

    /// A home cap right behind the ball, lined up with the top goal.
    private func shotAtTopGoal(settings: MatchSettings = MatchSettings()) -> MatchEngine {
        let discs: [Disc] = [
            .cap(id: 0, side: .home, at: Vec2(0, 20)),
            .ball(id: ballID, at: Vec2(0, 26)),
            .cap(id: 10, side: .away, at: Vec2(20, 40)),
        ]
        return MatchEngine(settings: settings, discs: discs, turn: .home)
    }

    func testOnlyTheActiveSideCanFlickItsOwnCaps() {
        var m = MatchEngine(settings: MatchSettings())
        XCTAssertEqual(m.activeSide, .home)
        XCTAssertFalse(m.canFlick(10))
        XCTAssertFalse(m.canFlick(ballID))
        XCTAssertFalse(m.flick(10, direction: Vec2(0, -1), power: 1))
        XCTAssertTrue(m.flick(3, direction: Vec2(0, 1), power: 0.2))
        XCTAssertNil(m.activeSide)
    }

    func testGoalIsDetectedAndScoredForTheAttacker() {
        var m = shotAtTopGoal()
        XCTAssertTrue(m.flick(0, direction: Vec2(0, 1), power: 0.9))
        let events = m.runUntilIdle()
        XCTAssertTrue(events.contains(.goal(scorer: .home, ownGoal: false, speed: m.stats.goals.first?.speed ?? 0)))
        XCTAssertEqual(m.score(for: .home), 1)
        XCTAssertEqual(m.score(for: .away), 0)
    }

    func testOwnGoalCountsForTheOpponent() {
        let discs: [Disc] = [
            .cap(id: 0, side: .home, at: Vec2(0, -20)),
            .ball(id: ballID, at: Vec2(0, -26)),
        ]
        var m = MatchEngine(settings: MatchSettings(), discs: discs, turn: .home)
        XCTAssertTrue(m.flick(0, direction: Vec2(0, -1), power: 0.9))
        let events = m.runUntilIdle()
        XCTAssertTrue(events.contains { if case .goal(.away, true, _) = $0 { return true } else { return false } })
        XCTAssertEqual(m.score(for: .away), 1)
    }

    func testAfterAGoalTheConcedingSideKicksOffFromFormation() {
        var m = shotAtTopGoal()
        _ = m.flick(0, direction: Vec2(0, 1), power: 0.9)
        let events = m.runUntilIdle()
        XCTAssertTrue(events.contains(.kickoff(.away)))
        XCTAssertEqual(m.activeSide, .away)
        XCTAssertEqual(m.world.ball?.pos, .zero)
        XCTAssertEqual(m.world.discs.filter { $0.kind == .cap }.count, 10)
    }

    func testTurnPassesWhenEverythingStops() {
        var m = MatchEngine(settings: MatchSettings())
        _ = m.flick(1, direction: Vec2(1, 0), power: 0.3)
        let events = m.runUntilIdle()
        XCTAssertTrue(events.contains(.turnStarted(.away)))
        XCTAssertEqual(m.activeSide, .away)
        XCTAssertTrue(m.world.isSettled)
    }

    func testLongTurnsAreStoppedAfterSixSeconds() {
        var settings = MatchSettings()
        settings.surface = .cafeTable
        var m = MatchEngine(settings: settings)
        _ = m.flick(4, direction: Vec2(1, 0.05), power: 1)
        var steps = 0
        while m.activeSide == nil && steps < 2000 {
            _ = m.step()
            steps += 1
        }
        XCTAssertLessThan(Double(steps) / World.stepsPerSecond, MatchEngine.maxTurnSeconds + 1.5)
    }

    func testTurnClockHandsTheTurnOver() {
        var m = MatchEngine(settings: MatchSettings())
        var events: [GameEvent] = []
        for _ in 0..<Int((MatchEngine.turnClockSeconds + 0.1) * World.stepsPerSecond) { events += m.step() }
        XCTAssertTrue(events.contains(.turnTimedOut(.home)))
        XCTAssertEqual(m.activeSide, .away)

        var relaxed = MatchSettings()
        relaxed.turnClock = false
        var n = MatchEngine(settings: relaxed)
        for _ in 0..<Int(30 * World.stepsPerSecond) { _ = n.step() }
        XCTAssertEqual(n.activeSide, .home)
    }

    func testGoalsFormatEndsAtTheTarget() {
        var settings = MatchSettings()
        settings.format = .goals(1)
        var m = shotAtTopGoal(settings: settings)
        _ = m.flick(0, direction: Vec2(0, 1), power: 0.9)
        let events = m.runUntilIdle()
        XCTAssertTrue(events.contains(.finished(winner: .home)))
        XCTAssertTrue(m.isFinished)
        XCTAssertEqual(m.winner, .home)
    }

    func testTimedFormatHasHalfTimeThenFullTime() {
        var settings = MatchSettings()
        settings.format = .time(minutes: 1)
        settings.turnClock = false
        var m = shotAtTopGoal(settings: settings)
        _ = m.flick(0, direction: Vec2(0, 1), power: 0.9)
        _ = m.runUntilIdle()
        XCTAssertEqual(m.score(for: .home), 1)
        var events: [GameEvent] = []
        for _ in 0..<Int(70 * World.stepsPerSecond) { events += m.step() }
        XCTAssertTrue(events.contains(.halfTime))
        XCTAssertEqual(m.half, 2)
        XCTAssertEqual(m.activeSide, .away, "the side that did not kick off first starts the second half")
        for _ in 0..<Int(62 * World.stepsPerSecond) { events += m.step() }
        XCTAssertTrue(events.contains(.finished(winner: .home)))
    }

    func testDrawAfterTimeGoesToGoldenGoalThenPenalties() {
        var settings = MatchSettings()
        settings.format = .time(minutes: 1)
        settings.turnClock = false
        var m = MatchEngine(settings: settings)
        var events: [GameEvent] = []
        for _ in 0..<Int(125 * World.stepsPerSecond) { events += m.step() }
        XCTAssertTrue(events.contains(.goldenGoal))
        XCTAssertTrue(m.isGoldenGoal)
        XCTAssertFalse(m.isFinished)

        for _ in 0..<MatchEngine.goldenGoalFlickLimit {
            guard let side = m.activeSide else { return XCTFail("no side to play") }
            let id = side == .home ? 1 : 11
            XCTAssertTrue(m.flick(id, direction: Vec2(1, 0), power: 0.05))
            events += m.runUntilIdle()
        }
        XCTAssertTrue(events.contains(.penaltiesStarted))
        XCTAssertEqual(m.phase, .penalties)
        XCTAssertNotNil(m.shootout)
    }

    func testGoldenGoalWins() {
        var settings = MatchSettings()
        settings.format = .time(minutes: 1)
        settings.turnClock = false
        var m = MatchEngine(settings: settings)
        for _ in 0..<Int(125 * World.stepsPerSecond) { _ = m.step() }
        XCTAssertTrue(m.isGoldenGoal)
        // Search the kick-off flicks for one that scores: the first goal must end the match at once.
        let kicker = Lineup.capID(side: .home, index: 4)
        var decided = false
        for k in 0..<400 where !decided {
            var attempt = m
            let angle = Double.pi / 2 + Double(k / 2 - 100) * 0.011
            guard attempt.flick(kicker, direction: .fromAngle(angle), power: k.isMultiple(of: 2) ? 1 : 0.8) else { continue }
            let events = attempt.runUntilIdle()
            if events.contains(where: { if case .goal(.home, _, _) = $0 { return true } else { return false } }) {
                XCTAssertTrue(events.contains(.finished(winner: .home)))
                decided = true
            }
        }
        XCTAssertTrue(decided)
    }

    func testKickoffPutsTheBallOnTheCentreSpot() {
        let discs = Lineup.kickoff(home: .f122, away: .f131, kickingOff: .away)
        XCTAssertEqual(discs.first { $0.kind == .ball }?.pos, .zero)
        XCTAssertEqual(discs.filter { $0.isKeeper }.count, 2)
        for side in Side.allCases {
            for d in discs where d.side == side {
                XCTAssertGreaterThanOrEqual(d.pos.y * side.attackDirection, -Arena.halfLength)
                XCTAssertLessThanOrEqual(d.pos.y * side.attackDirection, 0, "every cap starts in its own half")
            }
        }
    }

    func testFormationsAreDistinctAndMirrored() {
        XCTAssertEqual(Set(Formation.allCases.map(\.homePositions.description)).count, 3)
        for f in Formation.allCases {
            XCTAssertEqual(f.homePositions.count, 5)
            XCTAssertEqual(f.positions(for: .away).first, Vec2(0, Arena.halfLength - 4.5))
        }
    }
}
