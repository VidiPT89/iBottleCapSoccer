import Foundation

/// The five floors a match can be played on. Rules are the same everywhere; only the slide changes.
enum Surface: String, Codable, CaseIterable, Identifiable, Sendable {
    case grass
    case schoolyard
    case schoolDesk
    case cafeTable
    case kitchenTable

    var id: String { rawValue }

    /// Sliding deceleration of a cap, in units per second squared.
    var capDeceleration: Double {
        switch self {
        case .grass: return 38
        case .schoolyard: return 44
        case .schoolDesk: return 31
        case .cafeTable: return 19
        case .kitchenTable: return 35
        }
    }

    /// The ball rolls rather than slides, so it keeps its speed for longer.
    var ballDecelerationFactor: Double {
        switch self {
        case .grass: return 0.7
        case .schoolyard: return 0.72
        case .schoolDesk: return 0.66
        case .cafeTable: return 0.6
        case .kitchenTable: return 0.66
        }
    }

    var discRestitution: Double {
        switch self {
        case .kitchenTable: return 0.9
        default: return 0.82
        }
    }

    var boardRestitution: Double {
        switch self {
        case .grass: return 0.6
        case .schoolyard: return 0.55
        case .schoolDesk: return 0.62
        case .cafeTable: return 0.66
        case .kitchenTable: return 0.8
        }
    }
}
