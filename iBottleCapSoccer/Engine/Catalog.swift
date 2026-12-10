import Foundation

/// The drawing on top of a cap. Every design is drawn in code; none comes from a real brand.
enum CapMotif: String, Codable, CaseIterable, Sendable {
    case star, stripes, sun, anchor, number10, heart, wave, flower, checker, moon, pine, clover
    case rooster, lightning, crown, fish, swallow, key, bell, sailboat
    case trophy, diamond, gull, comet
}

enum CapRarity: String, Codable, CaseIterable, Sendable {
    case common, rare, golden
}

enum UnlockCondition: Codable, Equatable, Sendable {
    case starter
    case matchesPlayed(Int)
    case wins(Int)
    case goals(Int)
    case dailyCompleted(Int)
    case dailyStreak(Int)
    case winOn(Surface)
    case beatStar
    case cleanSheetWin
    case penaltiesWin
    case classicWin
    case cupsWon(Int)
    case leaguesWon(Int)
    case puzzleStars(Int)
}

struct CapDesign: Codable, Equatable, Identifiable, Sendable {
    var id: String
    var motif: CapMotif
    /// Base colour of the cap top, as 0xRRGGBB.
    var base: UInt32
    /// Colour of the drawing.
    var ink: UInt32
    var rarity: CapRarity
    var condition: UnlockCondition

    var isGolden: Bool { rarity == .golden }
}

struct Team: Codable, Equatable, Identifiable, Sendable {
    var id: String
    var name: String
    var code: String
    var primary: UInt32
    var secondary: UInt32
    var motif: CapMotif

    var capDesign: CapDesign {
        CapDesign(id: "team.\(id)", motif: motif, base: primary, ink: secondary, rarity: .common, condition: .starter)
    }
}

enum Catalog {
    static let caps: [CapDesign] = [
        CapDesign(id: "star", motif: .star, base: 0xC8302B, ink: 0xFFF4E0, rarity: .common, condition: .starter),
        CapDesign(id: "stripes", motif: .stripes, base: 0x1F5FAE, ink: 0xF5F1E6, rarity: .common, condition: .starter),
        CapDesign(id: "sun", motif: .sun, base: 0xF2B233, ink: 0xC4541C, rarity: .common, condition: .starter),
        CapDesign(id: "anchor", motif: .anchor, base: 0x173A5E, ink: 0xF2E9D8, rarity: .common, condition: .starter),
        CapDesign(id: "number10", motif: .number10, base: 0x2E8B57, ink: 0xFFFFFF, rarity: .common, condition: .matchesPlayed(3)),
        CapDesign(id: "heart", motif: .heart, base: 0xF4E6DA, ink: 0xD6336C, rarity: .common, condition: .wins(1)),
        CapDesign(id: "wave", motif: .wave, base: 0x138D90, ink: 0xE8FBF8, rarity: .common, condition: .goals(5)),
        CapDesign(id: "flower", motif: .flower, base: 0x8E6CC8, ink: 0xFFE27A, rarity: .common, condition: .matchesPlayed(10)),
        CapDesign(id: "checker", motif: .checker, base: 0xF7F7F2, ink: 0x1C1C1C, rarity: .common, condition: .goals(15)),
        CapDesign(id: "moon", motif: .moon, base: 0x1D2547, ink: 0xE6E9F5, rarity: .common, condition: .dailyCompleted(1)),
        CapDesign(id: "pine", motif: .pine, base: 0xEFE3C8, ink: 0x2F6B3A, rarity: .common, condition: .winOn(.schoolyard)),
        CapDesign(id: "clover", motif: .clover, base: 0xFFFFFF, ink: 0x2F9E44, rarity: .common, condition: .wins(3)),
        CapDesign(id: "rooster", motif: .rooster, base: 0x1A1A1A, ink: 0xE03131, rarity: .rare, condition: .wins(10)),
        CapDesign(id: "lightning", motif: .lightning, base: 0x202020, ink: 0xFCC419, rarity: .rare, condition: .beatStar),
        CapDesign(id: "crown", motif: .crown, base: 0x5F3DC4, ink: 0xF6C453, rarity: .rare, condition: .cleanSheetWin),
        CapDesign(id: "fish", motif: .fish, base: 0x3B82C4, ink: 0xFF8A3D, rarity: .rare, condition: .winOn(.cafeTable)),
        CapDesign(id: "swallow", motif: .swallow, base: 0xF3EFE6, ink: 0x1E2A3A, rarity: .rare, condition: .dailyStreak(3)),
        CapDesign(id: "key", motif: .key, base: 0x6B4226, ink: 0xE8C170, rarity: .rare, condition: .penaltiesWin),
        CapDesign(id: "bell", motif: .bell, base: 0xA61E2D, ink: 0xF1C76B, rarity: .rare, condition: .classicWin),
        CapDesign(id: "sailboat", motif: .sailboat, base: 0x9AD0EC, ink: 0x0F3D63, rarity: .rare, condition: .puzzleStars(24)),
        CapDesign(id: "goldTrophy", motif: .trophy, base: 0xD4A017, ink: 0x6E4B0A, rarity: .golden, condition: .cupsWon(1)),
        CapDesign(id: "goldSun", motif: .sun, base: 0xE0AC1F, ink: 0x7A4E06, rarity: .golden, condition: .dailyStreak(7)),
        CapDesign(id: "goldStar", motif: .star, base: 0xDDB035, ink: 0x6B470B, rarity: .golden, condition: .wins(25)),
        CapDesign(id: "goldDiamond", motif: .diamond, base: 0xC9A227, ink: 0xFFF6D5, rarity: .golden, condition: .leaguesWon(1)),
    ]

    static let teams: [Team] = [
        Team(id: "gulls", name: "Gaivotas do Cais", code: "GAI", primary: 0x1F6FB2, secondary: 0xFFFFFF, motif: .gull),
        Team(id: "roosters", name: "Galos da Feira", code: "GAL", primary: 0xC92A2A, secondary: 0x111111, motif: .rooster),
        Team(id: "lightning", name: "Relâmpago da Ladeira", code: "REL", primary: 0xF2C200, secondary: 0x1B1B1B, motif: .lightning),
        Team(id: "anchors", name: "Âncora do Molhe", code: "ANC", primary: 0x0B2E59, secondary: 0xE9D8A6, motif: .anchor),
        Team(id: "suns", name: "Sol do Largo", code: "SOL", primary: 0xE8590C, secondary: 0xFFE8A3, motif: .sun),
        Team(id: "moons", name: "Lua do Chafariz", code: "LUA", primary: 0x5C3D99, secondary: 0xF1ECFF, motif: .moon),
        Team(id: "pines", name: "Pinhal da Vila", code: "PIN", primary: 0x2B8A3E, secondary: 0xF4EBD0, motif: .pine),
        Team(id: "comets", name: "Cometa do Quiosque", code: "COM", primary: 0x0CA678, secondary: 0x0B1F1A, motif: .comet),
    ]

    static let defaultTeamID = "gulls"
    static let defaultCapID = "star"

    static func cap(_ id: String) -> CapDesign? { caps.first { $0.id == id } }

    static func team(_ id: String) -> Team { teams.first { $0.id == id } ?? teams[0] }

    static var starterCapIDs: Set<String> {
        Set(caps.filter { $0.condition == .starter }.map(\.id))
    }

    /// A rival different from `teamID`, picked deterministically from a seed.
    static func rival(for teamID: String, seed: UInt64) -> Team {
        let others = teams.filter { $0.id != teamID }
        var rng = SeededRandom(seed: seed)
        return others[rng.int(others.count)]
    }
}
