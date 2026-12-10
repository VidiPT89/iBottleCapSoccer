import XCTest
#if SWIFT_PACKAGE
@testable import BottleCapCore
#else
@testable import iBottleCapSoccer
#endif

final class StorageTests: XCTestCase {
    private func outcome(_ mode: GameMode = .quick, won: Bool = true, goals: Int = 3, against: Int = 1,
                         surface: Surface = .schoolDesk, level: RivalLevel? = .starter) -> MatchOutcome {
        MatchOutcome(mode: mode, playerGoals: goals, rivalGoals: against, playerWon: won,
                     surface: surface, level: level, bestShot: 50)
    }

    func testCatalogueHasTwentyFourCapsAndEightTeams() {
        XCTAssertEqual(Catalog.caps.count, 24)
        XCTAssertEqual(Set(Catalog.caps.map(\.id)).count, 24)
        XCTAssertEqual(Catalog.teams.count, 8)
        XCTAssertEqual(Set(Catalog.teams.map(\.code)).count, 8)
        for r in CapRarity.allCases { XCTAssertFalse(Catalog.caps.filter { $0.rarity == r }.isEmpty) }
        XCTAssertTrue(Catalog.caps.contains { $0.isGolden && $0.condition == .cupsWon(1) })
    }

    func testOneFlickEachIsTheDefaultEvenForOlderSaves() throws {
        XCTAssertFalse(SaveData().preferences.threeTouches)
        XCTAssertEqual(SaveData().surface, .grass)
        // Before, three touches was on by default and stored under its old key.
        let old = Data(#"{"version":2,"preferences":{"threeTouches":true,"level":"star"}}"#.utf8)
        let save = SaveStore.decode(old)
        XCTAssertFalse(save.preferences.threeTouches)
        XCTAssertEqual(save.preferences.level, .star)
        var on = SaveData()
        on.preferences.threeTouches = true
        let back = SaveStore.decode(try JSONEncoder().encode(on))
        XCTAssertTrue(back.preferences.threeTouches)
    }

    func testFreshSaveHasOnlyStarterCaps() {
        let save = SaveData(language: .en)
        XCTAssertEqual(save.unlockedCaps, Catalog.starterCapIDs)
        XCTAssertEqual(save.records, Records())
    }

    func testWinsGoalsAndSurfacesUnlockCaps() {
        var save = SaveData(language: .pt)
        let first = save.record(outcome(surface: .schoolyard))
        XCTAssertTrue(first.contains("heart"))
        XCTAssertTrue(first.contains("pine"))
        XCTAssertFalse(first.contains("wave"))
        let second = save.record(outcome(goals: 3))
        XCTAssertTrue(second.contains("wave"), "six goals passes the five-goal mark")
        XCTAssertEqual(save.records.wins, 2)
        XCTAssertEqual(save.records.bestRun, 2)
        _ = save.record(outcome(won: false, goals: 0, against: 3))
        XCTAssertEqual(save.records.currentRun, 0)
        XCTAssertEqual(save.records.losses, 1)
    }

    func testSpecialWinsUnlockRareCaps() {
        var save = SaveData(language: .pt)
        XCTAssertTrue(save.record(outcome(level: .star)).contains("lightning"))
        XCTAssertTrue(save.record(outcome(against: 0)).contains("crown"))
        XCTAssertTrue(save.record(outcome(.penalties)).contains("key"))
        XCTAssertTrue(save.record(outcome(.classic)).contains("bell"))
        XCTAssertTrue(save.record(outcome(surface: .cafeTable)).contains("fish"))
        XCTAssertTrue(save.recordCupWin().contains("goldTrophy"))
    }

    func testDailyChallengeUnlocks() {
        var save = SaveData(language: .pt)
        XCTAssertEqual(save.recordDaily(DayKey(year: 2026, month: 12, day: 1)), ["moon"])
        _ = save.recordDaily(DayKey(year: 2026, month: 12, day: 2))
        XCTAssertEqual(save.recordDaily(DayKey(year: 2026, month: 12, day: 3)), ["swallow"])
    }

    func testTrainingAndDailyMatchesDoNotCount() {
        var save = SaveData(language: .pt)
        XCTAssertEqual(save.record(outcome(.training)), [])
        XCTAssertEqual(save.records.matches, 0)
        _ = save.record(outcome(.twoPlayers))
        XCTAssertEqual(save.records.twoPlayerMatches, 1)
        XCTAssertEqual(save.records.matches, 0)
    }

    func testRoundTripKeepsEverything() throws {
        var save = SaveData(language: .en)
        save.settings.appearance = .dark
        save.settings.pauseSide = .left
        save.hiddenRules = [.classic, .quick]
        save.cup = CupState(playerTeam: "pines", seed: 3)
        _ = save.record(outcome())
        let data = try JSONEncoder().encode(save)
        XCTAssertEqual(SaveStore.decode(data), save)
    }

    func testVersionOneSaveIsMigrated() {
        let json = """
        {"version":1,"language":"en","theme":"dark","sound":false,"unlocked":["star","rooster","notACap"],
         "matches":12,"wins":11,"goals":40}
        """
        let save = SaveStore.decode(Data(json.utf8))
        XCTAssertEqual(save.version, SaveData.currentVersion)
        XCTAssertEqual(save.settings.language, .en)
        XCTAssertEqual(save.settings.appearance, .dark)
        XCTAssertFalse(save.settings.soundOn)
        XCTAssertTrue(save.unlockedCaps.contains("rooster"))
        XCTAssertFalse(save.unlockedCaps.contains("notACap"))
        XCTAssertEqual(save.records.losses, 1)
        XCTAssertTrue(save.unlockedCaps.contains("clover"), "conditions already met unlock on migration")
    }

    func testDamagedOrPartialSavesNeverFail() {
        XCTAssertEqual(SaveStore.decode(Data("not json".utf8)).version, SaveData.currentVersion)
        XCTAssertEqual(SaveStore.decode(Data("[1,2,3]".utf8)).unlockedCaps, Catalog.starterCapIDs)
        let partial = """
        {"version":2,"settings":{"language":"pt","appearance":"purple","volume":7},"capID":"goldTrophy",
         "teamID":"nobody","records":{"wins":"many","matches":4}}
        """
        let save = SaveStore.decode(Data(partial.utf8))
        XCTAssertEqual(save.settings.language, .pt)
        XCTAssertEqual(save.settings.appearance, .system)
        XCTAssertEqual(save.settings.volume, 1)
        XCTAssertEqual(save.capID, Catalog.defaultCapID, "a locked cap cannot be in use")
        XCTAssertEqual(save.teamID, Catalog.defaultTeamID)
        XCTAssertEqual(save.records.matches, 4)
        XCTAssertEqual(save.records.wins, 0)
    }

    func testUserDefaultsRoundTripAndReset() throws {
        let suite = "storage-tests-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        XCTAssertEqual(SaveStore.load(from: defaults).records, Records())
        var save = SaveData(language: .en)
        save.settings.appearance = .light
        _ = save.record(outcome())
        SaveStore.save(save, to: defaults)
        var loaded = SaveStore.load(from: defaults)
        XCTAssertEqual(loaded, save)
        loaded.resetProgress()
        XCTAssertEqual(loaded.records, Records())
        XCTAssertEqual(loaded.settings.appearance, .light, "settings survive a progress reset")
    }
}

final class LocalizationTests: XCTestCase {
    func testEveryKeyExistsInBothLanguages() {
        for key in L.allCases {
            XCTAssertFalse(key.entry.pt.isEmpty, "missing PT for \(key)")
            XCTAssertFalse(key.entry.en.isEmpty, "missing EN for \(key)")
        }
    }

    func testFormatPlaceholdersMatch() {
        func placeholders(_ s: String) -> [String] {
            let regex = try? NSRegularExpression(pattern: "%[@d]")
            let range = NSRange(s.startIndex..., in: s)
            return (regex?.matches(in: s, range: range) ?? []).compactMap { Range($0.range, in: s).map { String(s[$0]) } }
        }
        for key in L.allCases {
            XCTAssertEqual(placeholders(key.entry.pt), placeholders(key.entry.en), "\(key)")
        }
    }

    func testEveryCapHasANameInBothLanguages() {
        for cap in Catalog.caps {
            XCTAssertFalse(Strings.capName(cap.id, .pt).isEmpty, cap.id)
            XCTAssertFalse(Strings.capName(cap.id, .en).isEmpty, cap.id)
            XCTAssertFalse(Strings.condition(cap.condition, .pt).isEmpty)
        }
    }

    func testPortugueseIsFromPortugal() {
        let banned = ["tela", "configurações", "goleiro", " gol ", " time ", "celular", "você"]
        for key in L.allCases {
            let text = " " + key.entry.pt.lowercased() + " "
            for word in banned { XCTAssertFalse(text.contains(word), "\(key) uses \(word)") }
        }
    }

    func testLanguageFollowsTheSystemOnFirstLaunch() {
        XCTAssertEqual(AppLanguage.initial(preferred: ["pt-PT"]), .pt)
        XCTAssertEqual(AppLanguage.initial(preferred: ["pt-BR", "en"]), .pt)
        XCTAssertEqual(AppLanguage.initial(preferred: ["fr-FR"]), .en)
        XCTAssertEqual(AppLanguage.initial(preferred: []), .en)
    }

    func testFormattingUsesTheChosenLanguage() {
        XCTAssertEqual(Strings.format(.firstTo, .pt, 3), "Primeiro a 3")
        XCTAssertEqual(Strings.format(.firstTo, .en, 3), "First to 3")
        XCTAssertEqual(Strings.condition(.wins(1), .en), "Win a match")
        XCTAssertEqual(Strings.condition(.winOn(.cafeTable), .pt), "Ganha um jogo no piso «Mesa do Café»")
    }
}
