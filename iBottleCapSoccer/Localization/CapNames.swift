import Foundation

/// Names of the collectible caps in both languages.
enum CapNames {
    static func entry(_ id: String) -> (pt: String, en: String) {
        switch id {
        case "star": return ("Estrela", "Star")
        case "stripes": return ("Riscas", "Stripes")
        case "sun": return ("Sol", "Sun")
        case "anchor": return ("Âncora", "Anchor")
        case "number10": return ("Número 10", "Number 10")
        case "heart": return ("Coração", "Heart")
        case "wave": return ("Onda", "Wave")
        case "flower": return ("Flor", "Flower")
        case "checker": return ("Xadrez", "Checkers")
        case "moon": return ("Lua", "Moon")
        case "pine": return ("Pinheiro", "Pine")
        case "clover": return ("Trevo", "Clover")
        case "rooster": return ("Galo", "Rooster")
        case "lightning": return ("Relâmpago", "Lightning")
        case "crown": return ("Coroa", "Crown")
        case "fish": return ("Peixe", "Fish")
        case "swallow": return ("Andorinha", "Swallow")
        case "key": return ("Chave", "Key")
        case "bell": return ("Sino", "Bell")
        case "sailboat": return ("Barco à Vela", "Sailboat")
        case "goldTrophy": return ("Taça Dourada", "Golden Trophy")
        case "goldSun": return ("Sol Dourado", "Golden Sun")
        case "goldStar": return ("Estrela Dourada", "Golden Star")
        case "goldDiamond": return ("Diamante Dourado", "Golden Diamond")
        default: return ("", "")
        }
    }
}
