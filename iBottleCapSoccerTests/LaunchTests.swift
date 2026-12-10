#if !SWIFT_PACKAGE
import XCTest
@testable import iBottleCapSoccer

/// App-side checks that need the app model, so they only run in the Xcode test target.
@MainActor
final class LaunchTests: XCTestCase {
    private func freshApp() -> AppModel {
        AppModel(arguments: ["-uiTesting"])
    }

    func testCupAndLeagueKeepTheTeamTheyWereEnteredWith() {
        let app = freshApp()
        app.save.teamID = "gulls"
        app.save.cup = CupState(playerTeam: "gulls", seed: 11)
        app.save.league = LeagueState(playerTeam: "gulls", level: .starter, minutes: 1, seed: 12)
        // Changing team half way through must not swap the side that plays the competition.
        app.save.teamID = "suns"
        let cup = MatchLaunch.make(mode: .cup, app: app, awayTeam: app.save.cup?.opponent)
        let league = MatchLaunch.make(mode: .league, app: app, awayTeam: app.save.league?.opponent)
        XCTAssertEqual(cup.homeTeam, "gulls")
        XCTAssertEqual(league.homeTeam, "gulls")
        XCTAssertNotEqual(cup.homeTeam, cup.awayTeam)
        XCTAssertNotEqual(league.homeTeam, league.awayTeam)
        XCTAssertEqual(MatchLaunch.make(mode: .quick, app: app).homeTeam, "suns")
    }

    func testVoiceOverAimStartsAtTheBall() {
        let app = freshApp()
        let controller = MatchController(launch: MatchLaunch.make(mode: .quick, app: app), app: app)
        guard let cap = controller.world.discs.first(where: { $0.kind == .cap && $0.side == .home }),
              let ball = controller.world.disc(Lineup.ballID) else {
            return XCTFail("kick-off has no home cap or ball")
        }
        let aim = controller.aim(for: cap.id)
        XCTAssertEqual(aim.angle, (ball.pos - cap.pos).angle, accuracy: 1e-9)
    }

    func testRestartThrowsAwayAResultStillOnItsWay() async throws {
        let app = freshApp()
        let controller = MatchController(launch: MatchLaunch.puzzle(0, app: app), app: app)
        guard case .challenge(let engine) = controller.state,
              let flick = engine.spec.home.indices.first.map({ Lineup.capID(side: .home, index: $0) }) else {
            return XCTFail("challenge did not start")
        }
        // Spend every flick on purpose, straight back into our own half, so the challenge fails.
        for _ in 0..<engine.spec.flicks {
            controller.playerFlick(flick, direction: Vec2(0, -1), power: 0.05)
            for _ in 0..<2_000 where !controller.world.isSettled || controller.activeSide == nil {
                controller.advance(1.0 / 20)
            }
        }
        controller.restart()
        try await Task.sleep(for: .seconds(1.8))
        XCTAssertNil(controller.summary, "a result from before the restart showed up on the new game")
        XCTAssertEqual(app.save.puzzleStars[0], 0)
    }
}
#endif
