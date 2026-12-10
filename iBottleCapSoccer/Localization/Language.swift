import Foundation

enum AppLanguage: String, Codable, CaseIterable, Identifiable, Sendable {
    case pt
    case en

    var id: String { rawValue }

    /// Language names are always shown in their own language.
    var displayName: String {
        switch self {
        case .pt: return "Português (PT-PT)"
        case .en: return "English"
        }
    }

    var locale: Locale { Locale(identifier: self == .pt ? "pt_PT" : "en_GB") }

    /// Portuguese when the system prefers Portuguese, English otherwise.
    static func initial(preferred: [String] = Locale.preferredLanguages) -> AppLanguage {
        (preferred.first ?? "en").lowercased().hasPrefix("pt") ? .pt : .en
    }
}

/// Fixed credits, identical in every language.
enum Credits {
    static let developer = "Developed by David Arsénio Martins"
    static let website = "https://ividi.dev/"
    static let github = "https://github.com/VidiPT89/"
    static let privacy = "https://github.com/VidiPT89/iBottleCapSoccer/blob/main/PRIVACY.md"
}

enum Strings {
    static func get(_ key: L, _ language: AppLanguage) -> String {
        let e = key.entry
        return language == .pt ? e.pt : e.en
    }

    static func format(_ key: L, _ language: AppLanguage, _ args: CVarArg...) -> String {
        String(format: get(key, language), locale: language.locale, arguments: args)
    }

    static func capName(_ id: String, _ language: AppLanguage) -> String {
        let e = CapNames.entry(id)
        return language == .pt ? e.pt : e.en
    }

    static func surface(_ s: Surface, _ language: AppLanguage) -> String {
        switch s {
        case .grass: return get(.surfaceGrass, language)
        case .schoolyard: return get(.surfaceSchoolyard, language)
        case .schoolDesk: return get(.surfaceSchoolDesk, language)
        case .cafeTable: return get(.surfaceCafeTable, language)
        case .kitchenTable: return get(.surfaceKitchenTable, language)
        }
    }

    static func surfaceDetail(_ s: Surface, _ language: AppLanguage) -> String {
        switch s {
        case .grass: return get(.surfaceGrassDetail, language)
        case .schoolyard: return get(.surfaceSchoolyardDetail, language)
        case .schoolDesk: return get(.surfaceSchoolDeskDetail, language)
        case .cafeTable: return get(.surfaceCafeTableDetail, language)
        case .kitchenTable: return get(.surfaceKitchenTableDetail, language)
        }
    }

    static func level(_ l: RivalLevel, _ language: AppLanguage) -> String {
        switch l {
        case .substitute: return get(.levelSubstitute, language)
        case .starter: return get(.levelStarter, language)
        case .star: return get(.levelStar, language)
        }
    }

    static func rarity(_ r: CapRarity, _ language: AppLanguage) -> String {
        switch r {
        case .common: return get(.rarityCommon, language)
        case .rare: return get(.rarityRare, language)
        case .golden: return get(.rarityGolden, language)
        }
    }

    static func modeName(_ m: GameMode, _ language: AppLanguage) -> String {
        switch m {
        case .quick: return get(.modeQuick, language)
        case .twoPlayers: return get(.modeTwoPlayers, language)
        case .cup: return get(.modeCup, language)
        case .league: return get(.modeLeague, language)
        case .puzzles: return get(.modePuzzles, language)
        case .penalties: return get(.modePenalties, language)
        case .classic: return get(.modeClassic, language)
        case .daily: return get(.modeDaily, language)
        case .training: return get(.modeTraining, language)
        }
    }

    static func modeDetail(_ m: GameMode, _ language: AppLanguage) -> String {
        switch m {
        case .quick: return get(.modeQuickDetail, language)
        case .twoPlayers: return get(.modeTwoPlayersDetail, language)
        case .cup: return get(.modeCupDetail, language)
        case .league: return get(.modeLeagueDetail, language)
        case .puzzles: return get(.modePuzzlesDetail, language)
        case .penalties: return get(.modePenaltiesDetail, language)
        case .classic: return get(.modeClassicDetail, language)
        case .daily: return get(.modeDailyDetail, language)
        case .training: return get(.modeTrainingDetail, language)
        }
    }

    static func modeRules(_ m: GameMode, _ language: AppLanguage) -> String {
        switch m {
        case .quick: return get(.rulesQuick, language)
        case .twoPlayers: return get(.rulesTwoPlayers, language)
        case .cup: return get(.rulesCup, language)
        case .league: return get(.rulesLeague, language)
        case .puzzles: return get(.rulesPuzzles, language)
        case .penalties: return get(.rulesPenalties, language)
        case .classic: return get(.rulesClassic, language)
        case .daily: return get(.rulesDaily, language)
        case .training: return get(.rulesTraining, language)
        }
    }

    static func puzzleName(_ index: Int, _ language: AppLanguage) -> String {
        let keys: [L] = [.puzzleName0, .puzzleName1, .puzzleName2, .puzzleName3, .puzzleName4, .puzzleName5,
                         .puzzleName6, .puzzleName7, .puzzleName8, .puzzleName9, .puzzleName10, .puzzleName11]
        return keys.indices.contains(index) ? get(keys[index], language) : format(.puzzleNumber, language, index + 1)
    }

    static func cupRound(_ round: Int, _ language: AppLanguage) -> String {
        switch round {
        case 0: return get(.cupQuarterFinals, language)
        case 1: return get(.cupSemiFinals, language)
        default: return get(.cupFinal, language)
        }
    }

    static func condition(_ c: UnlockCondition, _ language: AppLanguage) -> String {
        switch c {
        case .starter: return get(.condStarter, language)
        case .matchesPlayed(let n): return format(.condMatches, language, n)
        case .wins(let n): return n == 1 ? get(.condWinOne, language) : format(.condWins, language, n)
        case .goals(let n): return format(.condGoals, language, n)
        case .dailyCompleted(let n): return n == 1 ? get(.condDailyOne, language) : format(.condDaily, language, n)
        case .dailyStreak(let n): return format(.condDailyStreak, language, n)
        case .winOn(let s): return format(.condWinOn, language, surface(s, language))
        case .beatStar: return get(.condBeatStar, language)
        case .cleanSheetWin: return get(.condCleanSheet, language)
        case .penaltiesWin: return get(.condPenaltiesWin, language)
        case .classicWin: return get(.condClassicWin, language)
        case .cupsWon(let n): return n == 1 ? get(.condCupOne, language) : format(.condCups, language, n)
        case .leaguesWon(let n): return n == 1 ? get(.condLeagueOne, language) : format(.condLeagues, language, n)
        case .puzzleStars(let n): return format(.condPuzzleStars, language, n)
        }
    }
}
