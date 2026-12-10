import XCTest
#if SWIFT_PACKAGE
@testable import BottleCapCore
#else
@testable import iBottleCapSoccer
#endif

final class PenaltyTests: XCTestCase {
    private func aim(from cap: Vec2, ball: Vec2, at target: Vec2) -> Vec2 {
        let ghost = ball - (target - ball).normalized * (Disc.capRadius + Disc.ballRadius)
        return ghost - cap
    }

    func testKeeperIsPlacedOnlyAlongTheLineAndWithinThePosts() {
        var p = PenaltyEngine(surface: .schoolDesk, first: .home)
        XCTAssertEqual(p.activeSide, .away, "the defender places the keeper first")
        XCTAssertFalse(p.canFlick(PenaltyEngine.shooterID))
        p.placeKeeper(x: 100)
        XCTAssertEqual(p.keeperX, PenaltyEngine.keeperLimit, accuracy: 1e-9)
        XCTAssertEqual(p.world.disc(PenaltyEngine.keeperID)?.pos.y, PenaltyEngine.keeperY)
        p.confirmKeeper()
        XCTAssertEqual(p.activeSide, .home)
        XCTAssertTrue(p.canFlick(PenaltyEngine.shooterID))
        XCTAssertFalse(p.canFlick(PenaltyEngine.keeperID))
    }

    func testAKickIntoTheOpenCornerScores() {
        var p = PenaltyEngine(surface: .schoolDesk, first: .home)
        p.placeKeeper(x: -PenaltyEngine.keeperLimit)
        p.confirmKeeper()
        let w = p.world
        let dir = aim(from: w.disc(PenaltyEngine.shooterID)!.pos, ball: w.ball!.pos, at: Vec2(5, Arena.halfLength + 2))
        XCTAssertTrue(p.flick(PenaltyEngine.shooterID, direction: dir, power: 0.9))
        let events = p.runUntilIdle()
        XCTAssertTrue(events.contains(.penaltyTaken(shooter: .home, scored: true)))
        XCTAssertEqual(p.goals(for: .home), 1)
        XCTAssertEqual(p.activeSide, .home, "now home defends the next kick")
        XCTAssertEqual(p.shooter, .away)
    }

    func testAKickStraightAtTheKeeperIsSaved() {
        var p = PenaltyEngine(surface: .schoolyard, first: .home)
        p.placeKeeper(x: 0)
        p.confirmKeeper()
        _ = p.flick(PenaltyEngine.shooterID, direction: Vec2(0, 1), power: 0.7)
        let events = p.runUntilIdle()
        XCTAssertTrue(events.contains(.penaltyTaken(shooter: .home, scored: false)))
    }

    func testShootoutDecisions() {
        XCTAssertNil(PenaltyEngine.decided([[true], [false]]))
        XCTAssertEqual(PenaltyEngine.decided([[true, true, true], [false, false, false]]), .home)
        XCTAssertNil(PenaltyEngine.decided([[true, true, true], [false, false]]))
        XCTAssertEqual(PenaltyEngine.decided([[false, false, false, false], [true, true, true]]), .away)
        let five = [true, false, true, false, true]
        XCTAssertNil(PenaltyEngine.decided([five, five]))
        XCTAssertNil(PenaltyEngine.decided([five + [true], five]), "sudden death waits for the reply")
        XCTAssertEqual(PenaltyEngine.decided([five + [true], five + [false]]), .home)
        XCTAssertEqual(PenaltyEngine.decided([five + [false], five + [true]]), .away)
    }
}

final class ClassicTests: XCTestCase {
    func testPassingBetweenTheOtherTwoKeepsTheTurn() {
        var c = ClassicEngine(surface: .schoolDesk)
        XCTAssertTrue(c.flick(0, direction: Vec2(0, 1), power: 0.38))
        let events = c.runUntilIdle()
        XCTAssertTrue(events.contains(.classic(.validPass, side: .home)), "\(events.filter { if case .physics = $0 { return false } else { return true } })")
        XCTAssertEqual(c.activeSide, .home)
    }

    func testTouchingACapHandsTheTurnOver() {
        var c = ClassicEngine(surface: .schoolDesk)
        let target = ClassicEngine.startPositions(.home)[1]
        let from = ClassicEngine.startPositions(.home)[0]
        _ = c.flick(0, direction: target - from, power: 0.5)
        let events = c.runUntilIdle()
        XCTAssertTrue(events.contains(.classic(.touched, side: .home)))
        XCTAssertEqual(c.activeSide, .away)
    }

    func testMissingTheGapHandsTheTurnOver() {
        var c = ClassicEngine(surface: .schoolDesk)
        _ = c.flick(0, direction: Vec2(-1, 0), power: 0.25)
        let events = c.runUntilIdle()
        XCTAssertTrue(events.contains(.classic(.missedGap, side: .home)))
        XCTAssertEqual(c.activeSide, .away)
    }

    func testAShotThroughTheGapIntoTheGoalScoresAndResetsTheCaps() {
        let caps = [
            Disc.cap(id: 0, side: .home, at: Vec2(0, 18)),
            Disc.cap(id: 1, side: .home, at: Vec2(-6.5, 26)),
            Disc.cap(id: 2, side: .home, at: Vec2(6.5, 26)),
        ] + ClassicEngine.startCaps(.away).map { d -> Disc in
            var moved = d
            moved.pos.x += moved.pos.x >= 0 ? 16 : -16
            return moved
        }
        var c = ClassicEngine(caps: caps, surface: .schoolDesk, first: .home, target: 2)
        XCTAssertTrue(c.flick(0, direction: Vec2(0, 1), power: 0.75))
        let events = c.runUntilIdle()
        XCTAssertTrue(events.contains(.classic(.goal, side: .home)))
        XCTAssertEqual(c.score(for: .home), 1)
        XCTAssertEqual(c.activeSide, .away, "after a goal the other side plays")
        XCTAssertEqual(c.world.disc(0)?.pos, ClassicEngine.startPositions(.home)[0])
    }

    func testReachingTheTargetWins() {
        let caps = [
            Disc.cap(id: 0, side: .home, at: Vec2(0, 18)),
            Disc.cap(id: 1, side: .home, at: Vec2(-6.5, 26)),
            Disc.cap(id: 2, side: .home, at: Vec2(6.5, 26)),
            Disc.cap(id: 10, side: .away, at: Vec2(-24, 0)),
            Disc.cap(id: 11, side: .away, at: Vec2(24, 0)),
            Disc.cap(id: 12, side: .away, at: Vec2(24, 10)),
        ]
        var c = ClassicEngine(caps: caps, surface: .schoolDesk, first: .home, target: 1)
        _ = c.flick(0, direction: Vec2(0, 1), power: 0.75)
        let events = c.runUntilIdle()
        XCTAssertTrue(events.contains(.finished(winner: .home)))
        XCTAssertEqual(c.winner, .home)
    }

    func testAGoalWithoutPassingTheGapDoesNotCount() {
        let caps = [
            Disc.cap(id: 0, side: .home, at: Vec2(0, 30)),
            Disc.cap(id: 1, side: .home, at: Vec2(-20, 0)),
            Disc.cap(id: 2, side: .home, at: Vec2(-14, 0)),
            Disc.cap(id: 10, side: .away, at: Vec2(-24, -30)),
            Disc.cap(id: 11, side: .away, at: Vec2(24, -30)),
            Disc.cap(id: 12, side: .away, at: Vec2(24, -20)),
        ]
        var c = ClassicEngine(caps: caps, surface: .schoolDesk, first: .home)
        _ = c.flick(0, direction: Vec2(0, 1), power: 0.6)
        let events = c.runUntilIdle()
        XCTAssertTrue(events.contains(.classic(.missedGap, side: .home)))
        XCTAssertEqual(c.score(for: .home), 0)
        XCTAssertEqual(c.world.disc(0)?.pos, ClassicEngine.startPositions(.home)[0])
    }
}

final class RivalTests: XCTestCase {
    func testEveryLevelProducesALegalPlan() {
        let m = MatchEngine(settings: MatchSettings(), kickoff: .away)
        for level in RivalLevel.allCases {
            var rng = SeededRandom(seed: 7)
            let plan = Rival.planMatchFlick(world: m.world, side: .away, level: level, rng: &rng)
            XCTAssertNotNil(plan)
            XCTAssertTrue(m.canFlick(plan!.capID), "\(level)")
            XCTAssertGreaterThan(plan!.power, 0)
            XCTAssertLessThanOrEqual(plan!.power, 1)
        }
    }

    func testRivalIsDeterministicForTheSameSeed() {
        let m = MatchEngine(settings: MatchSettings(), kickoff: .away)
        var a = SeededRandom(seed: 99), b = SeededRandom(seed: 99)
        XCTAssertEqual(Rival.planMatchFlick(world: m.world, side: .away, level: .starter, rng: &a),
                       Rival.planMatchFlick(world: m.world, side: .away, level: .starter, rng: &b))
    }

    func testStarFindsAnOpenGoal() {
        let discs: [Disc] = [
            .cap(id: 10, side: .away, at: Vec2(6, -14)),
            .ball(id: Lineup.ballID, at: Vec2(3, -24)),
            .cap(id: 0, side: .home, at: Vec2(-22, -40)),
        ]
        var m = MatchEngine(settings: MatchSettings(), discs: discs, turn: .away)
        var rng = SeededRandom(seed: 3)
        let plan = Rival.planMatchFlick(world: m.world, side: .away, level: .star, rng: &rng)!
        XCTAssertTrue(m.flick(plan.capID, direction: plan.direction, power: plan.power))
        _ = m.runUntilIdle()
        XCTAssertEqual(m.score(for: .away), 1)
    }

    func testStrongerRivalsScoreMoreOften() {
        func goals(_ level: RivalLevel) -> Int {
            var total = 0
            for seed in 0..<12 {
                var rng = SeededRandom(seed: UInt64(seed))
                let ballPos = Vec2(rng.range(-12, 12), rng.range(-30, -16))
                let discs: [Disc] = [
                    .cap(id: 10, side: .away, at: ballPos + Vec2(rng.range(-8, 8), 10)),
                    .ball(id: Lineup.ballID, at: ballPos),
                    .cap(id: 0, side: .home, keeper: true, at: Vec2(rng.range(-4, 4), -Arena.halfLength + 4.5)),
                ]
                var m = MatchEngine(settings: MatchSettings(), discs: discs, turn: .away)
                guard let plan = Rival.planMatchFlick(world: m.world, side: .away, level: level, rng: &rng) else { continue }
                _ = m.flick(plan.capID, direction: plan.direction, power: plan.power)
                _ = m.runUntilIdle()
                total += m.score(for: .away)
            }
            return total
        }
        XCTAssertGreaterThanOrEqual(goals(.star), goals(.substitute))
    }

    func testClassicAndPenaltyPlans() {
        let c = ClassicEngine(surface: .schoolDesk, first: .away)
        for level in RivalLevel.allCases {
            var rng = SeededRandom(seed: 11)
            let plan = Rival.planClassicFlick(engine: c, side: .away, level: level, rng: &rng)
            XCTAssertNotNil(plan)
            XCTAssertTrue(c.canFlick(plan!.capID))
        }
        var p = PenaltyEngine(surface: .schoolDesk, first: .away)
        p.placeKeeper(x: 0)
        p.confirmKeeper()
        var rng = SeededRandom(seed: 5)
        let plan = Rival.planPenalty(world: p.world, level: .star, rng: &rng)
        XCTAssertEqual(plan?.capID, PenaltyEngine.shooterID)
        for level in RivalLevel.allCases {
            let x = Rival.keeperX(level: level, rng: &rng)
            XCTAssertLessThanOrEqual(abs(x), PenaltyEngine.keeperLimit)
        }
    }
}

final class DailyChallengeTests: XCTestCase {
    func testSameDateGivesTheSameChallenge() {
        let day = DayKey(year: 2026, month: 12, day: 10)
        XCTAssertEqual(DailyChallenge.spec(for: day), DailyChallenge.spec(for: day))
    }

    func testDifferentDatesDiffer() {
        let a = DailyChallenge.spec(for: DayKey(year: 2026, month: 12, day: 10))
        let b = DailyChallenge.spec(for: DayKey(year: 2026, month: 12, day: 11))
        XCTAssertNotEqual(a, b)
    }

    func testChallengesAreSolvableAndWellFormed() {
        for d in 1...10 {
            let spec = DailyChallenge.spec(for: DayKey(year: 2027, month: 1, day: d))
            XCTAssertTrue(spec.verified)
            XCTAssertTrue((2...3).contains(spec.flicks))
            XCTAssertFalse(spec.home.isEmpty)
            let all = spec.home + spec.away + [spec.ball]
            for i in all.indices {
                for j in all.indices where j > i {
                    XCTAssertGreaterThan(all[i].distance(to: all[j]), Disc.capRadius + Disc.ballRadius)
                }
            }
        }
    }

    func testChallengeEngineCountsFlicksAndFails() {
        let spec = DailyChallenge.spec(for: DayKey(year: 2026, month: 12, day: 10))
        var c = ChallengeEngine(spec: spec)
        var events: [GameEvent] = []
        for _ in 0..<spec.flicks {
            XCTAssertTrue(c.flick(Lineup.capID(side: .home, index: 0), direction: Vec2(-1, -1), power: 0.1))
            events += c.runUntilIdle()
        }
        XCTAssertEqual(c.flicksLeft, 0)
        XCTAssertTrue(events.contains(.challengeFailed))
        XCTAssertTrue(c.isFinished)
    }

    func testFallbackChallengeCanBeSolved() {
        let spec = ChallengeSpec(day: DayKey(year: 2026, month: 1, day: 1), flicks: 2, surface: .schoolDesk,
                                 home: [Vec2(0, 14)], away: [Vec2(9, 43.5)], ball: Vec2(0, 22), verified: false)
        XCTAssertTrue(DailyChallenge.hasOneFlickSolution(spec))
    }

    func testDayOrdinalAndStreak() {
        XCTAssertEqual(DayKey(year: 1970, month: 1, day: 1).ordinal, 0)
        XCTAssertEqual(DayKey(year: 2024, month: 3, day: 1).ordinal - DayKey(year: 2024, month: 2, day: 28).ordinal, 2)
        XCTAssertEqual(DayKey(year: 2027, month: 1, day: 1).ordinal - DayKey(year: 2026, month: 12, day: 31).ordinal, 1)

        var s = DailyState()
        s.complete(DayKey(year: 2026, month: 12, day: 30))
        s.complete(DayKey(year: 2026, month: 12, day: 31))
        s.complete(DayKey(year: 2026, month: 12, day: 31))
        s.complete(DayKey(year: 2027, month: 1, day: 1))
        XCTAssertEqual(s.streak, 3)
        XCTAssertEqual(s.completed, 3)
        XCTAssertEqual(s.currentStreak(today: DayKey(year: 2027, month: 1, day: 2)), 3)
        XCTAssertEqual(s.currentStreak(today: DayKey(year: 2027, month: 1, day: 3)), 0)
        s.complete(DayKey(year: 2027, month: 1, day: 5))
        XCTAssertEqual(s.streak, 1)
        XCTAssertEqual(s.bestStreak, 3)
    }
}

final class TrainingTests: XCTestCase {
    func testAnyCapCanBeFlickedAndResetRestoresTheStart() {
        var t = TrainingEngine(formation: .f131, surface: .schoolDesk)
        let start = t.world
        XCTAssertTrue(t.flick(2, direction: Vec2(1, 1), power: 0.5))
        _ = t.runUntilIdle()
        XCTAssertTrue(t.flick(3, direction: Vec2(-1, 1), power: 0.5))
        _ = t.runUntilIdle()
        XCTAssertNotEqual(t.world, start)
        t.reset()
        XCTAssertEqual(t.world, start)
        XCTAssertFalse(t.isFinished)
    }
}

final class CupTests: XCTestCase {
    func testBracketHasEightDistinctTeamsAndThePlayer() {
        let cup = CupState(playerTeam: "suns", seed: 42)
        XCTAssertEqual(cup.alive.count, 8)
        XCTAssertEqual(Set(cup.alive).count, 8)
        XCTAssertEqual(cup.alive.first, "suns")
        XCTAssertNotNil(cup.opponent)
        XCTAssertEqual(cup.level, .substitute)
    }

    func testWinningThreeRoundsWinsTheCup() {
        var cup = CupState(playerTeam: "gulls", seed: 1)
        for round in 0..<3 {
            XCTAssertEqual(cup.round, round)
            XCTAssertEqual(cup.level, [RivalLevel.substitute, .starter, .star][round])
            cup.recordPlayerMatch(playerGoals: 3, rivalGoals: 1)
            XCTAssertTrue(cup.alive.contains("gulls"))
        }
        XCTAssertTrue(cup.won)
        XCTAssertEqual(cup.results.map(\.count), [4, 2, 1])
        XCTAssertNil(cup.opponent)
    }

    func testLosingEliminates() {
        var cup = CupState(playerTeam: "gulls", seed: 1)
        cup.recordPlayerMatch(playerGoals: 3, rivalGoals: 0)
        cup.recordPlayerMatch(playerGoals: 2, rivalGoals: 3)
        XCTAssertTrue(cup.eliminated)
        XCTAssertFalse(cup.won)
        XCTAssertEqual(cup.round, 1)
        cup.recordPlayerMatch(playerGoals: 3, rivalGoals: 0)
        XCTAssertEqual(cup.results.count, 2, "nothing more is recorded once out")
    }

    func testCupSurvivesASaveRoundTrip() throws {
        var cup = CupState(playerTeam: "moons", seed: 9)
        cup.recordPlayerMatch(playerGoals: 3, rivalGoals: 2)
        let data = try JSONEncoder().encode(cup)
        XCTAssertEqual(try JSONDecoder().decode(CupState.self, from: data), cup)
    }
}
