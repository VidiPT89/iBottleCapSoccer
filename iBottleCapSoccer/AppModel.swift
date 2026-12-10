import Observation
import SwiftUI

@Observable
@MainActor
final class AppModel {
    var save: SaveData {
        didSet {
            guard save != oldValue else { return }
            SaveStore.save(save, to: defaults)
            applySettings()
        }
    }

    /// Caps unlocked and not yet celebrated with the bottle animation.
    var pendingUnlocks: [String] = []

    @ObservationIgnored let audio = Synth()
    @ObservationIgnored let haptics = Haptics()
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored let isUITesting: Bool

    init(arguments: [String] = ProcessInfo.processInfo.arguments) {
        isUITesting = arguments.contains("-uiTesting")
        if isUITesting, let suite = UserDefaults(suiteName: "ui-tests") {
            // Interface tests always start from a clean install.
            suite.removePersistentDomain(forName: "ui-tests")
            defaults = suite
        } else {
            defaults = .standard
        }
        var loaded = SaveStore.load(from: defaults)
        if let i = arguments.firstIndex(of: "-lang"), arguments.indices.contains(i + 1),
           let lang = AppLanguage(rawValue: arguments[i + 1]) {
            loaded.settings.language = lang
        }
        if let i = arguments.firstIndex(of: "-look"), arguments.indices.contains(i + 1),
           let look = Appearance(rawValue: arguments[i + 1]) {
            loaded.settings.appearance = look
        }
        if arguments.contains("-showcase") {
            AppModel.fillShowcase(&loaded)
        }
        save = loaded
        applySettings()
    }

    var language: AppLanguage { save.settings.language }
    var settings: Settings { save.settings }

    func t(_ key: L) -> String { Strings.get(key, language) }

    func f(_ key: L, _ args: CVarArg...) -> String {
        String(format: Strings.get(key, language), locale: language.locale, arguments: args)
    }

    var today: DayKey { DayKey(date: Date()) }

    var playerTeam: Team { Catalog.team(save.teamID) }

    var playerCap: CapDesign { Catalog.cap(save.capID) ?? playerTeam.capDesign }

    func tap() {
        haptics.tap()
        audio.play(.tap, gain: 0.5)
    }

    private func applySettings() {
        audio.enabled = save.settings.soundOn
        audio.volume = Float(save.settings.volume)
        haptics.enabled = save.settings.haptics
    }

    // MARK: Progress

    func record(_ outcome: MatchOutcome) -> [String] {
        let fresh = save.record(outcome)
        pendingUnlocks += fresh
        return fresh
    }

    func recordCupMatch(playerGoals: Int, rivalGoals: Int) -> [String] {
        guard var cup = save.cup else { return [] }
        cup.recordPlayerMatch(playerGoals: playerGoals, rivalGoals: rivalGoals)
        save.cup = cup
        guard cup.won else { return [] }
        let fresh = save.recordCupWin()
        pendingUnlocks += fresh
        return fresh
    }

    func recordLeagueMatch(playerGoals: Int, rivalGoals: Int) -> [String] {
        guard var league = save.league, !league.isOver else { return [] }
        league.recordPlayerMatch(playerGoals: playerGoals, rivalGoals: rivalGoals)
        save.league = league
        guard league.isOver, league.playerWon else { return [] }
        let fresh = save.recordLeagueWin()
        pendingUnlocks += fresh
        return fresh
    }

    func recordPuzzle(_ index: Int, stars: Int) -> [String] {
        let fresh = save.recordPuzzle(index, stars: stars)
        pendingUnlocks += fresh
        return fresh
    }

    func recordDaily() -> [String] {
        let fresh = save.recordDaily(today)
        pendingUnlocks += fresh
        return fresh
    }

    func resetProgress() {
        save.resetProgress()
        pendingUnlocks = []
    }

    /// A lived-in save for the store screenshots: some caps, a few records, a cup under way.
    private static func fillShowcase(_ save: inout SaveData) {
        save.records.matches = 23
        save.records.wins = 16
        save.records.losses = 7
        save.records.goalsFor = 58
        save.records.goalsAgainst = 31
        save.records.bestRun = 6
        save.records.currentRun = 3
        save.records.cleanSheets = 4
        save.records.starWins = 2
        save.records.classicWins = 1
        save.records.bestShot = 131
        save.records.surfaceWins = [Surface.schoolyard.rawValue: 9, Surface.cafeTable.rawValue: 4]
        save.daily.streak = 4
        save.daily.bestStreak = 4
        save.daily.completed = 6
        save.daily.lastCompleted = DayKey(date: Date().addingTimeInterval(-86_400))
        save.puzzleStars = [3, 3, 2, 3, 1, 2, 0, 0, 0, 0, 0, 0]
        var league = LeagueState(playerTeam: "suns", level: .starter, minutes: 2, seed: 2026)
        for (mine, theirs) in [(3, 1), (2, 2), (4, 2)] { league.recordPlayerMatch(playerGoals: mine, rivalGoals: theirs) }
        save.league = league
        _ = save.refreshUnlocks()
        save.capID = "lightning"
        save.teamID = "suns"
    }
}
