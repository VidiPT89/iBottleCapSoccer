import XCTest

final class iBottleCapSoccerUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
    }

    private func launch(_ extra: [String] = ["-lang", "pt", "-look", "light"]) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting"] + extra
        app.launch()
        return app
    }

    /// A home card, scrolling down to it if needed.
    private func card(_ app: XCUIApplication, _ id: String) -> XCUIElement {
        let card = app.buttons["card.\(id)"]
        var tries = 0
        while !(card.exists && card.isHittable) && tries < 4 {
            app.swipeUp()
            tries += 1
        }
        return card
    }

    private func skipIntro(_ app: XCUIApplication) {
        let intro = app.descendants(matching: .any)["intro"]
        if intro.firstMatch.waitForExistence(timeout: 3) { intro.firstMatch.tap() }
        XCTAssertTrue(app.buttons["playButton"].waitForExistence(timeout: 5))
    }

    func testIntroShowsCreditsInOrderAndCanBeSkipped() {
        let app = launch()
        // The credits fade in one after another; the GitHub line is the last one.
        let github = app.staticTexts["introGithub"]
        XCTAssertTrue(github.waitForExistence(timeout: 6))
        let developer = app.staticTexts["introDeveloper"]
        let site = app.staticTexts["introSite"]
        XCTAssertEqual(developer.label, "Developed by David Arsénio Martins")
        XCTAssertEqual(site.label, "https://ividi.dev/")
        XCTAssertEqual(github.label, "https://github.com/VidiPT89/")
        XCTAssertLessThan(developer.frame.minY, site.frame.minY)
        XCTAssertLessThan(site.frame.minY, github.frame.minY)
        app.descendants(matching: .any)["intro"].firstMatch.tap()
        XCTAssertTrue(app.buttons["playButton"].waitForExistence(timeout: 3))
    }

    func testIntroLeavesOnItsOwn() {
        let app = launch()
        XCTAssertTrue(app.buttons["playButton"].waitForExistence(timeout: 6))
        let gone = NSPredicate(format: "exists == false")
        expectation(for: gone, evaluatedWith: app.descendants(matching: .any)["intro"].firstMatch)
        waitForExpectations(timeout: 3)
    }

    func testStartPauseAndLeaveAMatch() {
        let app = launch()
        skipIntro(app)
        app.buttons["playButton"].tap()
        app.buttons["rulesStart"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["scoreboard"].waitForExistence(timeout: 5))
        app.buttons["pauseButton"].tap()
        XCTAssertTrue(app.buttons["resumeButton"].waitForExistence(timeout: 2))
        app.buttons["resumeButton"].tap()
        app.buttons["pauseButton"].tap()
        app.buttons["leaveButton"].tap()
        XCTAssertTrue(app.buttons["playButton"].waitForExistence(timeout: 3))
    }

    func testARealPullAndReleaseFlicksACap() {
        let app = launch()
        skipIntro(app)
        card(app, "modes").tap()
        app.buttons["mode.training"].tap()
        app.buttons["rulesStart"].tap()
        app.buttons["setupStart"].tap()
        let pitch = app.descendants(matching: .any)["pitch"]
        XCTAssertTrue(pitch.waitForExistence(timeout: 5))
        // Formation 1-2-2: a forward stands at (14, -14) in pitch units, y up.
        let start = pitchPoint(app, 14, -14)
        let end = start.withOffset(CGVector(dx: -10, dy: 90))
        start.press(forDuration: 0.2, thenDragTo: end)
        let flicked = NSPredicate(format: "value ENDSWITH ' 1'")
        expectation(for: flicked, evaluatedWith: pitch)
        waitForExpectations(timeout: 3)
    }

    func testSwitchingLanguageAndAppearanceAppliesAtOnce() {
        let app = launch()
        skipIntro(app)
        card(app, "settings").tap()
        XCTAssertTrue(app.navigationBars["Definições"].waitForExistence(timeout: 3))
        app.buttons["languagePicker"].tap()
        app.buttons["English"].tap()
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 3))
        app.buttons["Dark"].tap()
        XCTAssertTrue(app.buttons["Dark"].isSelected)
        app.buttons["System"].tap()
        XCTAssertTrue(app.buttons["System"].isSelected)
        XCTAssertTrue(app.staticTexts["aboutDeveloper"].exists || app.cells.staticTexts["Developed by David Arsénio Martins"].exists
                      || { app.swipeUp(); return app.staticTexts["aboutDeveloper"].waitForExistence(timeout: 2) }())
    }

    func testCollectionAndRecordsOnAFreshInstall() {
        let app = launch(["-lang", "en", "-look", "dark"])
        skipIntro(app)
        card(app, "collection").tap()
        XCTAssertTrue(app.buttons["cap.star"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.buttons["cap.rooster"].label.hasPrefix("Locked"))
        app.buttons["cap.star"].tap()
        XCTAssertTrue(app.staticTexts["In use"].waitForExistence(timeout: 2))
        app.buttons["Close"].tap()
        app.navigationBars.buttons.element(boundBy: 0).tap()
        card(app, "records").tap()
        XCTAssertTrue(app.staticTexts["recordsEmpty"].waitForExistence(timeout: 3))
    }

    func testLeaveAMatchAndContinueItFromHome() {
        let app = launch()
        skipIntro(app)
        XCTAssertFalse(app.buttons["continueMatch"].exists)
        app.buttons["playButton"].tap()
        app.buttons["rulesStart"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["scoreboard"].waitForExistence(timeout: 5))
        // One flick, so the match is saved when the turn changes.
        let kicker = pitchPoint(app, 0, -5.5)
        kicker.press(forDuration: 0.2, thenDragTo: kicker.withOffset(CGVector(dx: 0, dy: 100)))
        sleep(4)
        app.buttons["pauseButton"].tap()
        app.buttons["leaveButton"].tap()
        let resume = app.buttons["continueMatch"]
        XCTAssertTrue(resume.waitForExistence(timeout: 3))
        resume.tap()
        XCTAssertTrue(app.descendants(matching: .any)["scoreboard"].waitForExistence(timeout: 5))
        let pitch = app.descendants(matching: .any)["pitch"]
        XCTAssertTrue(pitch.exists)
        app.buttons["pauseButton"].tap()
        app.buttons["leaveButton"].tap()
        XCTAssertTrue(app.buttons["discardMatch"].waitForExistence(timeout: 3))
        app.buttons["discardMatch"].tap()
        // Throwing a match away asks first.
        let confirm = app.buttons["Descartar"].firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: 3))
        XCTAssertTrue(app.buttons["continueMatch"].exists)
        confirm.tap()
        let gone = NSPredicate(format: "exists == false")
        expectation(for: gone, evaluatedWith: app.buttons["continueMatch"])
        waitForExpectations(timeout: 3)
    }

    func testStartALeagueSeasonAndPlayTheFirstRound() {
        let app = launch()
        skipIntro(app)
        card(app, "league").tap()
        let start = app.buttons["newLeague"]
        XCTAssertTrue(start.waitForExistence(timeout: 3))
        if !start.isHittable { app.swipeUp() }
        start.tap()
        XCTAssertTrue(app.descendants(matching: .any)["leagueTable"].waitForExistence(timeout: 3))
        app.buttons["leaguePlay"].tap()
        app.buttons["rulesStart"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["scoreboard"].waitForExistence(timeout: 5))
        app.buttons["pauseButton"].tap()
        app.buttons["leaveButton"].tap()
        XCTAssertTrue(app.buttons["leaguePlay"].waitForExistence(timeout: 3))
    }

    func testChallengesOpenOneAfterAnother() {
        let app = launch()
        skipIntro(app)
        card(app, "puzzles").tap()
        let first = app.buttons["puzzle.0"]
        XCTAssertTrue(first.waitForExistence(timeout: 3))
        XCTAssertTrue(first.isEnabled)
        XCTAssertEqual(app.buttons["puzzle.1"].value as? String, "Supera o anterior para abrir")
        first.tap()
        app.buttons["rulesStart"].tap()
        XCTAssertTrue(app.staticTexts["flicksLeft"].waitForExistence(timeout: 5))
    }

    func testOneFlickEachUnlessThreeTouchesIsSwitchedOn() {
        let app = launch()
        skipIntro(app)
        card(app, "modes").tap()
        app.buttons["mode.quick"].tap()
        app.buttons["rulesStart"].tap()
        let toggle = app.switches["threeTouchesToggle"]
        XCTAssertTrue(toggle.waitForExistence(timeout: 3))
        // One flick each is the usual rule; three touches is an option.
        XCTAssertEqual(toggle.value as? String, "0")
        toggle.switches.firstMatch.tap()
        XCTAssertEqual(toggle.value as? String, "1")
        app.buttons["setupStart"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["touches"].waitForExistence(timeout: 5))
    }

    func testLandscapeOnIPad() throws {
        guard UIDevice.current.userInterfaceIdiom == .pad else { throw XCTSkip("iPad only") }
        let app = launch()
        skipIntro(app)
        XCUIDevice.shared.orientation = .landscapeLeft
        app.buttons["playButton"].tap()
        app.buttons["rulesStart"].tap()
        let board = app.descendants(matching: .any)["scoreboard"]
        XCTAssertTrue(board.waitForExistence(timeout: 5))
        XCTAssertLessThan(board.frame.maxX, app.windows.firstMatch.frame.width * 0.35, "panels sit beside the pitch")
        XCUIDevice.shared.orientation = .portrait
    }

    /// Writes the README screenshots when SCREENSHOT_DIR is set (dark mode, English).
    func testCaptureScreenshots() throws {
        guard let dir = ProcessInfo.processInfo.environment["SCREENSHOT_DIR"] else { throw XCTSkip("SCREENSHOT_DIR not set") }
        let app = launch(["-lang", "en", "-look", "dark", "-showcase"])
        skipIntro(app)
        sleep(2)
        try save(app, "home", dir)
        card(app, "collection").tap()
        sleep(2)
        try save(app, "collection", dir)
        app.navigationBars.buttons.element(boundBy: 0).tap()
        app.buttons["playButton"].tap()
        app.buttons["rulesStart"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["scoreboard"].waitForExistence(timeout: 5))
        sleep(1)
        // Kick off: the cap behind the ball, pulled back and slightly to the side.
        let kicker = pitchPoint(app, 0, -5.5)
        // Held for a moment before letting go, so the aim guide can be seen.
        kicker.press(forDuration: 0.2, thenDragTo: kicker.withOffset(CGVector(dx: 22, dy: 110)),
                     withVelocity: .default, thenHoldForDuration: 2.5)
        usleep(450_000)
        try save(app, "match", dir)
    }

    /// Screen coordinate of a pitch point, using the same fit as the scene: between the two bars.
    private func pitchPoint(_ app: XCUIApplication, _ x: Double, _ y: Double) -> XCUICoordinate {
        let top = app.descendants(matching: .any)["scoreboard"].frame
        let bottom = app.descendants(matching: .any)["turnBar"].frame
        let screen = app.windows.firstMatch.frame
        let rect = CGRect(x: 8, y: top.minY + 86, width: screen.width - 16, height: (bottom.maxY + 6 - 92) - (top.minY + 86))
        let scale = min(rect.width / 66, rect.height / 112)
        let point = CGPoint(x: rect.midX + CGFloat(x) * scale, y: rect.midY - CGFloat(y) * scale)
        return app.windows.firstMatch.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: point.x, dy: point.y))
    }

    private func save(_ app: XCUIApplication, _ name: String, _ dir: String) throws {
        let data = XCUIScreen.main.screenshot().pngRepresentation
        try data.write(to: URL(fileURLWithPath: dir).appendingPathComponent("\(name).png"))
    }
}
