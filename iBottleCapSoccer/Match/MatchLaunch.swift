import Foundation

/// Everything needed to start a game from any screen.
struct MatchLaunch: Hashable, Identifiable {
    let id = UUID()
    var mode: GameMode
    var settings: MatchSettings
    var homeTeam: String
    var awayTeam: String
    var level: RivalLevel
    var seed: UInt64
    /// The fixed challenge to play, for `.puzzles`.
    var puzzle: Int?
    /// Carries on from the saved match instead of a kick-off.
    var resumed: MatchSnapshot?

    @MainActor
    static func make(mode: GameMode, app: AppModel, awayTeam: String? = nil, level: RivalLevel? = nil) -> MatchLaunch {
        let save = app.save
        let prefs = save.preferences
        let seed = UInt64.random(in: 1...UInt64.max)
        var settings = MatchSettings()
        settings.surface = save.surface
        settings.homeFormation = prefs.formation
        settings.format = prefs.format
        settings.turnClock = true
        settings.threeTouches = prefs.threeTouches
        var home = save.teamID
        var away = awayTeam ?? Catalog.rival(for: save.teamID, seed: seed).id
        switch mode {
        case .twoPlayers:
            away = prefs.player2Team == save.teamID ? Catalog.rival(for: save.teamID, seed: seed).id : prefs.player2Team
            settings.awayFormation = prefs.player2Formation
            settings.turnClock = save.settings.turnClock
        case .cup:
            // The cup is played to the end with the team it was entered with.
            home = save.cup?.playerTeam ?? home
            settings.format = .goals(CupState.goalsToWin)
            settings.awayFormation = Formation.allCases[Int(seed % 3)]
        case .league:
            home = save.league?.playerTeam ?? home
            settings.format = .time(minutes: save.league?.minutes ?? 2)
            settings.allowsDraw = true
            settings.awayFormation = Formation.allCases[Int(seed % 3)]
        default:
            settings.awayFormation = Formation.allCases[Int(seed % 3)]
        }
        return MatchLaunch(mode: mode, settings: settings, homeTeam: home, awayTeam: away,
                           level: level ?? prefs.level, seed: seed)
    }

    /// One of the twelve fixed challenges.
    @MainActor
    static func puzzle(_ index: Int, app: AppModel) -> MatchLaunch {
        var launch = make(mode: .puzzles, app: app)
        launch.puzzle = index
        launch.settings.surface = Puzzles.all[min(max(index, 0), Puzzles.count - 1)].surface
        return launch
    }

    /// The match left half way, if there is one and it still fits the cup or the league as they stand.
    @MainActor
    static func resume(app: AppModel) -> MatchLaunch? {
        guard let saved = app.save.resume, SavedMatch.canSave(saved.mode) else { return nil }
        switch saved.mode {
        case .cup:
            guard let cup = app.save.cup, !cup.isOver, cup.opponent == saved.awayTeam else { return nil }
        case .league:
            guard let league = app.save.league, !league.isOver, league.opponent == saved.awayTeam else { return nil }
        default:
            break
        }
        return MatchLaunch(mode: saved.mode, settings: saved.snapshot.settings, homeTeam: saved.homeTeam,
                           awayTeam: saved.awayTeam, level: saved.level, seed: saved.seed, resumed: saved.snapshot)
    }

    /// A launch is one particular game: two launches are equal only when they are the same one.
    static func == (a: MatchLaunch, b: MatchLaunch) -> Bool { a.id == b.id }

    func hash(into hasher: inout Hasher) { hasher.combine(id) }

    /// Sides played by a person; the rest belong to the rival.
    func isHuman(_ side: Side) -> Bool {
        switch mode {
        case .twoPlayers: return true
        case .daily, .training, .puzzles: return side == .home
        case .quick, .cup, .league, .penalties, .classic: return side == .home
        }
    }
}

struct DiscFrame: Equatable {
    var id: Int
    var kind: Disc.Kind
    var side: Side?
    var isKeeper: Bool
    var pos: Vec2
    var angle: Double

    init(_ d: Disc, pos: Vec2? = nil) {
        id = d.id
        kind = d.kind
        side = d.side
        isKeeper = d.isKeeper
        self.pos = pos ?? d.pos
        angle = d.angle
    }

    /// Identifies the drawn piece: ids are reused between penalty kicks by different sides.
    var nodeKey: String { "\(id)-\(side?.rawValue ?? -1)" }
}

struct Banner: Equatable, Identifiable {
    enum Style { case goal, info, warning, success }
    let id = UUID()
    var title: String
    var subtitle: String?
    var style: Style
}

struct PullPreview: Equatable {
    var capID: Int
    var direction: Vec2
    var power: Double
}

struct MatchSummary: Equatable {
    var title: String
    var subtitle: String?
    var homeScore: Int
    var awayScore: Int
    var playerWon: Bool
    var bestShotKmh: Int
    var flicks: Int
    var newCaps: [String]
    var showsNextRound: Bool
    var isDaily: Bool
    /// Label of the button that carries on: next cup round, next league round or next challenge.
    var nextLabel: String? = nil
    /// Stars won in a fixed challenge.
    var stars: Int? = nil
    /// Cup and league games count once: they carry on from their own screen, never replayed here.
    var canPlayAgain = true
}

/// What the HUD shows. Only republished when something visible changes.
struct HUDState: Equatable {
    var homeScore = 0
    var awayScore = 0
    var activeSide: Side?
    var clockText: String?
    var turnFraction: Double?
    var halfLabel: String?
    var goldenGoal = false
    var kicks: [[Bool]]?
    var placingKeeper = false
    var flicksLeft: Int?
    var trainingGoals: Int?
    var flicks = 0
    /// Touches left this turn, with the three-touch rule.
    var touchesLeft: Int?
}
