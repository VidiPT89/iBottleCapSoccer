import Foundation

enum Formation: String, Codable, CaseIterable, Identifiable, Sendable {
    case f122 = "1-2-2"
    case f131 = "1-3-1"
    case f113 = "1-1-3"

    var id: String { rawValue }

    /// Positions for the home side (bottom half). The first entry is always the keeper.
    var homePositions: [Vec2] {
        let keeper = Vec2(0, -Arena.halfLength + 4.5)
        switch self {
        case .f122:
            return [keeper, Vec2(-12, -30), Vec2(12, -30), Vec2(-14, -14), Vec2(14, -14)]
        case .f131:
            return [keeper, Vec2(0, -32), Vec2(-17, -20), Vec2(17, -20), Vec2(0, -12)]
        case .f113:
            return [keeper, Vec2(0, -30), Vec2(-18, -14), Vec2(0, -17), Vec2(18, -14)]
        }
    }

    func positions(for side: Side) -> [Vec2] {
        side == .home ? homePositions : homePositions.map { Vec2(-$0.x, -$0.y) }
    }
}

enum Lineup {
    static let ballID = 100

    /// Disc ids: home caps 0...4, away caps 10...14, ball 100.
    static func capID(side: Side, index: Int) -> Int { side == .home ? index : 10 + index }

    static func capIndex(_ id: Int) -> Int { id % 10 }

    static func caps(for side: Side, formation: Formation) -> [Disc] {
        formation.positions(for: side).enumerated().map { i, p in
            Disc.cap(id: capID(side: side, index: i), side: side, keeper: i == 0, at: p)
        }
    }

    static func kickoff(home: Formation, away: Formation, kickingOff: Side) -> [Disc] {
        var discs = caps(for: .home, formation: home) + caps(for: .away, formation: away)
        // The side that kicks off gets its most advanced cap just behind the ball.
        if let i = discs.lastIndex(where: { $0.side == kickingOff }) {
            discs[i].pos = Vec2(0, -kickingOff.attackDirection * 5.5)
        }
        discs.append(.ball(id: ballID, at: .zero))
        return discs
    }
}
