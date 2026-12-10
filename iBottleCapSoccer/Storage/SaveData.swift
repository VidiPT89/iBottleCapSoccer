import Foundation

enum Appearance: String, Codable, CaseIterable, Identifiable, Sendable {
    case system, light, dark
    var id: String { rawValue }
}

enum PullSensitivity: String, Codable, CaseIterable, Identifiable, Sendable {
    case low, medium, high
    var id: String { rawValue }

    /// Finger distance, in points, for a full-power flick.
    var fullPowerDistance: Double {
        switch self {
        case .low: return 150
        case .medium: return 115
        case .high: return 85
        }
    }
}

enum HandSide: String, Codable, CaseIterable, Identifiable, Sendable {
    case left, right
    var id: String { rawValue }
}

struct Settings: Codable, Equatable, Sendable {
    var language: AppLanguage
    var appearance: Appearance = .system
    var soundOn = true
    var volume = 0.8
    var haptics = true
    var aimLine = true
    var sensitivity: PullSensitivity = .medium
    var turnClock = true
    var pauseSide: HandSide = .right

    init(language: AppLanguage = AppLanguage.initial()) {
        self.language = language
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = Settings()
        language = c.lenient(.language) ?? d.language
        appearance = c.lenient(.appearance) ?? d.appearance
        soundOn = c.lenient(.soundOn) ?? d.soundOn
        volume = (c.lenient(.volume) ?? d.volume).clamped(0, 1)
        haptics = c.lenient(.haptics) ?? d.haptics
        aimLine = c.lenient(.aimLine) ?? d.aimLine
        sensitivity = c.lenient(.sensitivity) ?? d.sensitivity
        turnClock = c.lenient(.turnClock) ?? d.turnClock
        pauseSide = c.lenient(.pauseSide) ?? d.pauseSide
    }
}

struct Records: Codable, Equatable, Sendable {
    var matches = 0
    var wins = 0
    var losses = 0
    var goalsFor = 0
    var goalsAgainst = 0
    var currentRun = 0
    var bestRun = 0
    var cleanSheets = 0
    var starWins = 0
    var penaltyWins = 0
    var classicWins = 0
    var cupsWon = 0
    var leaguesWon = 0
    var draws = 0
    var twoPlayerMatches = 0
    var bestShot = 0.0
    var surfaceWins: [String: Int] = [:]

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        matches = c.lenient(.matches) ?? 0
        wins = c.lenient(.wins) ?? 0
        losses = c.lenient(.losses) ?? 0
        goalsFor = c.lenient(.goalsFor) ?? 0
        goalsAgainst = c.lenient(.goalsAgainst) ?? 0
        currentRun = c.lenient(.currentRun) ?? 0
        bestRun = c.lenient(.bestRun) ?? 0
        cleanSheets = c.lenient(.cleanSheets) ?? 0
        starWins = c.lenient(.starWins) ?? 0
        penaltyWins = c.lenient(.penaltyWins) ?? 0
        classicWins = c.lenient(.classicWins) ?? 0
        cupsWon = c.lenient(.cupsWon) ?? 0
        leaguesWon = c.lenient(.leaguesWon) ?? 0
        draws = c.lenient(.draws) ?? 0
        twoPlayerMatches = c.lenient(.twoPlayerMatches) ?? 0
        bestShot = c.lenient(.bestShot) ?? 0
        surfaceWins = c.lenient(.surfaceWins) ?? [:]
    }

    var winRate: Int { matches > 0 ? Int((Double(wins) / Double(matches) * 100).rounded()) : 0 }

    func wins(on surface: Surface) -> Int { surfaceWins[surface.rawValue] ?? 0 }
}

struct DailyState: Codable, Equatable, Sendable {
    var lastCompleted: DayKey?
    var streak = 0
    var bestStreak = 0
    var completed = 0

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        lastCompleted = c.lenient(.lastCompleted)
        streak = c.lenient(.streak) ?? 0
        bestStreak = c.lenient(.bestStreak) ?? 0
        completed = c.lenient(.completed) ?? 0
    }

    func isDone(on day: DayKey) -> Bool { lastCompleted == day }

    /// The streak still alive today: it survives until the end of the day after the last success.
    func currentStreak(today: DayKey) -> Int {
        guard let last = lastCompleted else { return 0 }
        return today.ordinal - last.ordinal <= 1 ? streak : 0
    }

    mutating func complete(_ day: DayKey) {
        if lastCompleted == day { return }
        if let last = lastCompleted, day.ordinal - last.ordinal == 1 {
            streak += 1
        } else {
            streak = 1
        }
        lastCompleted = day
        bestStreak = max(bestStreak, streak)
        completed += 1
    }
}

/// A match left half way, with what is needed to put it back on the pitch.
struct SavedMatch: Codable, Equatable, Sendable {
    var mode: GameMode
    var homeTeam: String
    var awayTeam: String
    var level: RivalLevel
    var seed: UInt64
    var snapshot: MatchSnapshot

    /// Only matches with a ball and a score can be resumed.
    static func canSave(_ mode: GameMode) -> Bool {
        [.quick, .twoPlayers, .cup, .league].contains(mode)
    }
}

/// The last choices made before a match, reused by the big Play button.
struct MatchPreferences: Codable, Equatable, Sendable {
    var formation: Formation = .f122
    var format: MatchFormat = .goals(3)
    var level: RivalLevel = .starter
    var player2Team = "roosters"
    var player2Formation: Formation = .f122
    /// Off by default: one flick each, as the game is usually played. Stored under a new key, so
    /// older saves that had it on by default start with the usual rule.
    var threeTouches = false

    enum CodingKeys: String, CodingKey {
        case formation, format, level, player2Team, player2Formation
        case threeTouches = "threeTouchRule"
    }

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = MatchPreferences()
        formation = c.lenient(.formation) ?? d.formation
        format = c.lenient(.format) ?? d.format
        level = c.lenient(.level) ?? d.level
        player2Team = c.lenient(.player2Team) ?? d.player2Team
        player2Formation = c.lenient(.player2Formation) ?? d.player2Formation
        threeTouches = c.lenient(.threeTouches) ?? d.threeTouches
    }
}

struct SaveData: Codable, Equatable, Sendable {
    static let currentVersion = 2

    var version = SaveData.currentVersion
    var settings = Settings()
    var unlockedCaps: Set<String> = Catalog.starterCapIDs
    var teamID = Catalog.defaultTeamID
    var capID = Catalog.defaultCapID
    var surface: Surface = .grass
    var preferences = MatchPreferences()
    var records = Records()
    var daily = DailyState()
    var cup: CupState?
    var league: LeagueState?
    /// Stars won in each fixed challenge, 0 to 3.
    var puzzleStars = [Int](repeating: 0, count: Puzzles.count)
    var resume: SavedMatch?
    var hiddenRules: Set<GameMode> = []

    init(language: AppLanguage = AppLanguage.initial()) {
        settings = Settings(language: language)
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = SaveData()
        version = c.lenient(.version) ?? d.version
        settings = c.lenient(.settings) ?? d.settings
        unlockedCaps = (c.lenient(.unlockedCaps) ?? d.unlockedCaps).union(Catalog.starterCapIDs)
            .filter { Catalog.cap($0) != nil }
        teamID = Catalog.team(c.lenient(.teamID) ?? d.teamID).id
        let cap: String = c.lenient(.capID) ?? d.capID
        capID = unlockedCaps.contains(cap) ? cap : Catalog.defaultCapID
        surface = c.lenient(.surface) ?? d.surface
        preferences = c.lenient(.preferences) ?? d.preferences
        records = c.lenient(.records) ?? d.records
        daily = c.lenient(.daily) ?? d.daily
        cup = c.lenient(.cup)
        league = c.lenient(.league)
        let stars: [Int] = c.lenient(.puzzleStars) ?? []
        puzzleStars = (0..<Puzzles.count).map { stars.indices.contains($0) ? min(3, max(0, stars[$0])) : 0 }
        resume = c.lenient(.resume)
        let hidden: [String] = c.lenient(.hiddenRules) ?? []
        hiddenRules = Set(hidden.compactMap(GameMode.init(rawValue:)))
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(version, forKey: .version)
        try c.encode(settings, forKey: .settings)
        try c.encode(unlockedCaps.sorted(), forKey: .unlockedCaps)
        try c.encode(teamID, forKey: .teamID)
        try c.encode(capID, forKey: .capID)
        try c.encode(surface, forKey: .surface)
        try c.encode(preferences, forKey: .preferences)
        try c.encode(records, forKey: .records)
        try c.encode(daily, forKey: .daily)
        try c.encodeIfPresent(cup, forKey: .cup)
        try c.encodeIfPresent(league, forKey: .league)
        try c.encode(puzzleStars, forKey: .puzzleStars)
        try c.encodeIfPresent(resume, forKey: .resume)
        try c.encode(hiddenRules.map(\.rawValue).sorted(), forKey: .hiddenRules)
    }

    private enum CodingKeys: String, CodingKey {
        case version, settings, unlockedCaps, teamID, capID, surface, preferences, records, daily, cup, league
        case puzzleStars, resume, hiddenRules
    }
}

extension KeyedDecodingContainer {
    /// Decodes a value if present and valid; a missing or malformed field never fails the whole save.
    func lenient<T: Decodable>(_ key: Key) -> T? {
        (try? decodeIfPresent(T.self, forKey: key)) ?? nil
    }
}
