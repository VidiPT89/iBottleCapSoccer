import Foundation

/// What a finished game tells the records, seen from the player (the home side).
struct MatchOutcome: Equatable, Sendable {
    var mode: GameMode
    var playerGoals: Int
    var rivalGoals: Int
    var playerWon: Bool
    var surface: Surface
    var level: RivalLevel?
    var bestShot: Double
    /// A league match that ended level.
    var draw = false
}

extension SaveData {
    /// Applies a finished match and returns the ids of caps unlocked by it.
    mutating func record(_ o: MatchOutcome) -> [String] {
        switch o.mode {
        case .training, .daily, .puzzles:
            return []
        case .twoPlayers:
            records.twoPlayerMatches += 1
            return refreshUnlocks()
        case .quick, .cup, .league, .penalties, .classic:
            break
        }
        records.matches += 1
        if o.mode != .penalties {
            records.goalsFor += o.playerGoals
            records.goalsAgainst += o.rivalGoals
        }
        records.bestShot = max(records.bestShot, o.bestShot)
        if o.playerWon {
            records.wins += 1
            records.currentRun += 1
            records.bestRun = max(records.bestRun, records.currentRun)
            records.surfaceWins[o.surface.rawValue, default: 0] += 1
            if o.level == .star { records.starWins += 1 }
            if o.mode == .penalties { records.penaltyWins += 1 }
            if o.mode == .classic { records.classicWins += 1 }
            if o.rivalGoals == 0 && o.mode != .penalties { records.cleanSheets += 1 }
        } else if o.draw {
            records.draws += 1
            records.currentRun = 0
        } else {
            records.losses += 1
            records.currentRun = 0
        }
        return refreshUnlocks()
    }

    /// Applies a won cup final.
    mutating func recordCupWin() -> [String] {
        records.cupsWon += 1
        return refreshUnlocks()
    }

    /// Applies a finished league season.
    mutating func recordLeagueWin() -> [String] {
        records.leaguesWon += 1
        return refreshUnlocks()
    }

    /// Keeps the best result of a fixed challenge.
    mutating func recordPuzzle(_ index: Int, stars: Int) -> [String] {
        guard puzzleStars.indices.contains(index) else { return [] }
        puzzleStars[index] = max(puzzleStars[index], min(3, max(0, stars)))
        return refreshUnlocks()
    }

    var totalPuzzleStars: Int { puzzleStars.reduce(0, +) }

    /// Applies a solved daily challenge and returns new unlocks.
    mutating func recordDaily(_ day: DayKey) -> [String] {
        daily.complete(day)
        return refreshUnlocks()
    }

    func isMet(_ c: UnlockCondition) -> Bool {
        switch c {
        case .starter: return true
        case .matchesPlayed(let n): return records.matches + records.twoPlayerMatches >= n
        case .wins(let n): return records.wins >= n
        case .goals(let n): return records.goalsFor >= n
        case .dailyCompleted(let n): return daily.completed >= n
        case .dailyStreak(let n): return daily.bestStreak >= n
        case .winOn(let s): return records.wins(on: s) > 0
        case .beatStar: return records.starWins > 0
        case .cleanSheetWin: return records.cleanSheets > 0
        case .penaltiesWin: return records.penaltyWins > 0
        case .classicWin: return records.classicWins > 0
        case .cupsWon(let n): return records.cupsWon >= n
        case .leaguesWon(let n): return records.leaguesWon >= n
        case .puzzleStars(let n): return totalPuzzleStars >= n
        }
    }

    /// Unlocks every cap whose condition is now met, in catalogue order.
    mutating func refreshUnlocks() -> [String] {
        var fresh: [String] = []
        for cap in Catalog.caps where !unlockedCaps.contains(cap.id) && isMet(cap.condition) {
            unlockedCaps.insert(cap.id)
            fresh.append(cap.id)
        }
        return fresh
    }

    /// Erases progress but keeps the settings.
    mutating func resetProgress() {
        let kept = settings
        self = SaveData(language: kept.language)
        settings = kept
    }
}

/// Reads and writes the save. A missing, old or damaged save never stops the app.
enum SaveStore {
    static let key = "save"

    static func load(from defaults: UserDefaults) -> SaveData {
        guard let data = defaults.data(forKey: key) else { return SaveData() }
        return decode(data)
    }

    static func save(_ save: SaveData, to defaults: UserDefaults) {
        if let data = try? JSONEncoder().encode(save) {
            defaults.set(data, forKey: key)
        }
    }

    static func decode(_ data: Data) -> SaveData {
        guard let object = try? JSONSerialization.jsonObject(with: data), let dict = object as? [String: Any] else {
            return SaveData()
        }
        let version = dict["version"] as? Int ?? 1
        if version < 2 {
            return migrateV1(dict)
        }
        var save = (try? JSONDecoder().decode(SaveData.self, from: data)) ?? SaveData()
        save.version = SaveData.currentVersion
        _ = save.refreshUnlocks()
        return save
    }

    /// Version 1 kept a flat dictionary: language, theme, unlocked caps and a few totals.
    static func migrateV1(_ dict: [String: Any]) -> SaveData {
        var save = SaveData()
        if let raw = dict["language"] as? String, let lang = AppLanguage(rawValue: raw) {
            save.settings.language = lang
        }
        if let raw = dict["theme"] as? String, let look = Appearance(rawValue: raw) {
            save.settings.appearance = look
        }
        if let sound = dict["sound"] as? Bool { save.settings.soundOn = sound }
        if let caps = dict["unlocked"] as? [String] {
            save.unlockedCaps.formUnion(caps.filter { Catalog.cap($0) != nil })
        }
        save.records.matches = dict["matches"] as? Int ?? 0
        save.records.wins = dict["wins"] as? Int ?? 0
        save.records.losses = max(0, save.records.matches - save.records.wins)
        save.records.goalsFor = dict["goals"] as? Int ?? 0
        _ = save.refreshUnlocks()
        return save
    }
}
