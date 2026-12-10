import XCTest
#if SWIFT_PACKAGE
@testable import BottleCapCore
#else
@testable import iBottleCapSoccer
#endif

final class ThreeTouchTests: XCTestCase {
    private let ballID = Lineup.ballID

    /// A home cap a little behind the ball, which sits far from both goals.
    private func touchSetup(threeTouches: Bool) -> MatchEngine {
        var settings = MatchSettings()
        settings.threeTouches = threeTouches
        let discs: [Disc] = [
            .cap(id: 0, side: .home, at: Vec2(0, -20)),
            .ball(id: ballID, at: Vec2(0, -12)),
            .cap(id: 10, side: .away, at: Vec2(22, 30)),
        ]
        return MatchEngine(settings: settings, discs: discs, turn: .home)
    }

    func testReachingTheBallGivesAnotherTouch() {
        var m = touchSetup(threeTouches: true)
        XCTAssertEqual(m.touchesLeft, 3)
        XCTAssertTrue(m.flick(0, direction: Vec2(0, 1), power: 0.25))
        let events = m.runUntilIdle()
        XCTAssertTrue(events.contains(.extraTouch(.home)))
        XCTAssertEqual(m.activeSide, .home)
        XCTAssertEqual(m.touchesLeft, 2)
    }

    func testMissingTheBallPassesTheTurn() {
        var m = touchSetup(threeTouches: true)
        XCTAssertTrue(m.flick(0, direction: Vec2(1, 0), power: 0.3))
        _ = m.runUntilIdle()
        XCTAssertEqual(m.activeSide, .away)
        XCTAssertEqual(m.touchesLeft, 3)
    }

    func testThreeTouchesAtMostThenTheTurnPasses() {
        var m = touchSetup(threeTouches: true)
        for touch in 1...3 {
            XCTAssertEqual(m.activeSide, .home, "touch \(touch)")
            guard let cap = m.world.disc(0)?.pos, let ball = m.world.ball?.pos else { return XCTFail("missing discs") }
            XCTAssertTrue(m.flick(0, direction: (ball - cap).normalized, power: min(1, 0.12 + cap.distance(to: ball) / 60)))
            _ = m.runUntilIdle()
        }
        XCTAssertEqual(m.activeSide, .away)
    }

    func testWithoutTheRuleEveryFlickPassesTheTurn() {
        var m = touchSetup(threeTouches: false)
        XCTAssertNil(m.touchesLeft)
        XCTAssertTrue(m.flick(0, direction: Vec2(0, 1), power: 0.25))
        let events = m.runUntilIdle()
        XCTAssertFalse(events.contains(.extraTouch(.home)))
        XCTAssertEqual(m.activeSide, .away)
    }

    func testLeagueMatchesCanEndLevel() {
        var settings = MatchSettings()
        settings.format = .time(minutes: 1)
        settings.allowsDraw = true
        settings.turnClock = false
        var m = MatchEngine(settings: settings)
        var events: [GameEvent] = []
        for _ in 0..<Int(200 * World.stepsPerSecond) where !m.isFinished {
            events += m.step()
        }
        XCTAssertTrue(m.isFinished)
        XCTAssertNil(m.winner)
        XCTAssertTrue(events.contains(.finished(winner: nil)))
        XCTAssertFalse(events.contains(.goldenGoal))
    }
}

final class ResumeTests: XCTestCase {
    func testASnapshotRebuildsTheSameMatch() throws {
        var settings = MatchSettings()
        settings.format = .time(minutes: 2)
        settings.threeTouches = true
        var m = MatchEngine(settings: settings)
        XCTAssertTrue(m.flick(3, direction: Vec2(0.3, 1).normalized, power: 0.7))
        _ = m.runUntilIdle()
        let snapshot = try XCTUnwrap(m.snapshot)
        let data = try JSONEncoder().encode(snapshot)
        let decoded = try JSONDecoder().decode(MatchSnapshot.self, from: data)
        var resumed = MatchEngine(snapshot: decoded)
        XCTAssertEqual(resumed.world.discs, m.world.discs)
        XCTAssertEqual(resumed.activeSide, m.activeSide)
        XCTAssertEqual(resumed.clock, m.clock, accuracy: 1e-9)
        XCTAssertEqual(resumed.score(for: .home), m.score(for: .home))
        // Both carry on identically from here.
        let side = try XCTUnwrap(m.activeSide)
        let id = Lineup.capID(side: side, index: 2)
        XCTAssertTrue(m.flick(id, direction: Vec2(0, side.attackDirection), power: 0.8))
        XCTAssertTrue(resumed.flick(id, direction: Vec2(0, side.attackDirection), power: 0.8))
        _ = m.runUntilIdle()
        _ = resumed.runUntilIdle()
        XCTAssertEqual(resumed.world.discs, m.world.discs)
    }

    func testNoSnapshotWhilePiecesMove() {
        var m = MatchEngine(settings: MatchSettings())
        XCTAssertNotNil(m.snapshot)
        _ = m.flick(3, direction: Vec2(0, 1), power: 0.5)
        XCTAssertNil(m.snapshot)
    }

    func testSavedMatchSurvivesTheSaveRoundTrip() throws {
        var save = SaveData(language: .en)
        let m = MatchEngine(settings: MatchSettings())
        let snapshot = try XCTUnwrap(m.snapshot)
        save.resume = SavedMatch(mode: .quick, homeTeam: "gulls", awayTeam: "suns", level: .star, seed: 42, snapshot: snapshot)
        let decoded = SaveStore.decode(try JSONEncoder().encode(save))
        XCTAssertEqual(decoded.resume, save.resume)
        XCTAssertTrue(SavedMatch.canSave(.league))
        XCTAssertFalse(SavedMatch.canSave(.daily))
    }
}

final class LeagueTests: XCTestCase {
    private func league() -> LeagueState { LeagueState(playerTeam: "gulls", level: .starter, minutes: 2, seed: 99) }

    func testEveryTeamMeetsEveryOtherTwiceOncePerRound() {
        let l = league()
        XCTAssertEqual(l.rounds.count, 14)
        var pairs: [String: Int] = [:]
        for round in l.rounds {
            XCTAssertEqual(round.count, 4)
            let teams = round.flatMap { [$0.home, $0.away] }
            XCTAssertEqual(Set(teams).count, 8, "each team plays once per round")
            for f in round {
                XCTAssertNotEqual(f.home, f.away)
                pairs["\(f.home)>\(f.away)", default: 0] += 1
            }
        }
        // 56 ordered pairs: every team hosts every other team exactly once.
        XCTAssertEqual(pairs.count, 56)
        XCTAssertTrue(pairs.values.allSatisfy { $0 == 1 })
    }

    func testThePlayerPlaysEveryRoundAndTheSeasonEnds() {
        var l = league()
        for _ in 0..<14 {
            XCTAssertNotNil(l.opponent)
            l.recordPlayerMatch(playerGoals: 2, rivalGoals: 1)
        }
        XCTAssertTrue(l.isOver)
        XCTAssertNil(l.opponent)
        XCTAssertTrue(l.rounds.joined().allSatisfy { $0.homeGoals != nil && $0.awayGoals != nil })
        let me = l.table().first { $0.team == "gulls" }
        XCTAssertEqual(me?.points, 42)
        XCTAssertEqual(me?.played, 14)
        XCTAssertEqual(l.champion, "gulls")
        XCTAssertTrue(l.playerWon)
    }

    func testTableOrderAndTotalsAreConsistent() {
        var l = league()
        for r in 0..<14 { l.recordPlayerMatch(playerGoals: r % 3, rivalGoals: 1) }
        let table = l.table()
        XCTAssertEqual(table.count, 8)
        XCTAssertEqual(table.map(\.played), Array(repeating: 14, count: 8))
        XCTAssertEqual(table.map(\.goalsFor).reduce(0, +), table.map(\.goalsAgainst).reduce(0, +))
        for (a, b) in zip(table, table.dropFirst()) {
            XCTAssertTrue(a.points > b.points || (a.points == b.points && a.goalDifference >= b.goalDifference))
        }
        let wins = table.map(\.won).reduce(0, +), losses = table.map(\.lost).reduce(0, +)
        XCTAssertEqual(wins, losses)
    }

    func testTheSameSeedGivesTheSameSeason() {
        var a = league(), b = league()
        a.recordPlayerMatch(playerGoals: 1, rivalGoals: 1)
        b.recordPlayerMatch(playerGoals: 1, rivalGoals: 1)
        XCTAssertEqual(a, b)
    }

    func testLeagueDrawsAndTitlesAreRecorded() {
        var save = SaveData(language: .en)
        _ = save.record(MatchOutcome(mode: .league, playerGoals: 1, rivalGoals: 1, playerWon: false, surface: .schoolyard,
                                     level: .starter, bestShot: 0, draw: true))
        XCTAssertEqual(save.records.draws, 1)
        XCTAssertEqual(save.records.losses, 0)
        XCTAssertEqual(save.records.matches, 1)
        let fresh = save.recordLeagueWin()
        XCTAssertTrue(fresh.contains("goldDiamond"))
    }
}

final class PuzzleTests: XCTestCase {
    func testTwelveDistinctWellFormedChallenges() {
        XCTAssertEqual(Puzzles.all.count, Puzzles.count)
        for (i, p) in Puzzles.all.enumerated() {
            XCTAssertEqual(p.puzzle, i)
            XCTAssertEqual(p.flicks, Puzzles.flicks)
            let w = p.makeWorld()
            let discs = w.discs
            for (a, b) in discs.enumerated().flatMap({ a in discs.dropFirst(a.offset + 1).map { (a.element, $0) } }) {
                XCTAssertGreaterThan(a.pos.distance(to: b.pos), a.radius + b.radius, "overlap in challenge \(i)")
            }
            for d in discs {
                XCTAssertLessThan(abs(d.pos.x) + d.radius, Arena.halfWidth, "challenge \(i)")
                XCTAssertLessThan(abs(d.pos.y) + d.radius, Arena.halfLength, "challenge \(i)")
            }
        }
        XCTAssertEqual(Set(Puzzles.all.map { $0.home + [$0.ball] }).count, Puzzles.count)
    }

    func testEveryChallengeHasAOneFlickSolution() {
        for (i, p) in Puzzles.all.enumerated() {
            let solution = Puzzles.oneFlickSolution(p)
            XCTAssertNotNil(solution, "challenge \(i) has no one-flick solution")
            if let s = solution {
                var engine = ChallengeEngine(spec: p)
                XCTAssertTrue(engine.flick(s.capID, direction: .fromAngle(s.angle), power: s.power))
                let events = engine.runUntilIdle()
                XCTAssertTrue(events.contains(.challengeSucceeded), "challenge \(i)")
            }
        }
    }

    func testStarsAndOpening() {
        XCTAssertEqual(Puzzles.stars(flicksUsed: 1), 3)
        XCTAssertEqual(Puzzles.stars(flicksUsed: 2), 2)
        XCTAssertEqual(Puzzles.stars(flicksUsed: 3), 1)
        var stars = [Int](repeating: 0, count: Puzzles.count)
        XCTAssertTrue(Puzzles.isOpen(0, stars: stars))
        XCTAssertFalse(Puzzles.isOpen(1, stars: stars))
        stars[0] = 1
        XCTAssertTrue(Puzzles.isOpen(1, stars: stars))
        XCTAssertFalse(Puzzles.isOpen(2, stars: stars))
    }

    func testBestStarsAreKeptAndUnlockTheSailboat() {
        var save = SaveData(language: .en)
        _ = save.recordPuzzle(0, stars: 3)
        _ = save.recordPuzzle(0, stars: 1)
        XCTAssertEqual(save.puzzleStars[0], 3)
        var fresh: [String] = []
        for i in 1..<Puzzles.count { fresh += save.recordPuzzle(i, stars: 2) }
        XCTAssertEqual(save.totalPuzzleStars, 25)
        XCTAssertTrue(fresh.contains("sailboat"))
    }
}
