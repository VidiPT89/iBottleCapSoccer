import Foundation

/// Twelve fixed challenges, drawn by hand. Each one is proven to have a one-flick solution by the tests,
/// and you get three flicks: one flick is three stars, two is two, three is one.
enum Puzzles {
    static let flicks = 3
    static let count = 12

    static let all: [ChallengeSpec] = [
        spec(0, .schoolyard, home: [Vec2(0, 20)], ball: Vec2(0, 28), away: [Vec2(6, 43.5)]),
        spec(1, .schoolDesk, home: [Vec2(-20, 10)], ball: Vec2(-12, 24), away: [Vec2(2, 43.5), Vec2(8, 32)]),
        spec(2, .cafeTable, home: [Vec2(0, 6)], ball: Vec2(0, 18), away: [Vec2(6, 43.5), Vec2(-6.5, 28), Vec2(6.5, 28)]),
        spec(3, .kitchenTable, home: [Vec2(-20, 0)], ball: Vec2(-8, 16),
             away: [Vec2(0, 43.5), Vec2(-12, 27), Vec2(-5.5, 27), Vec2(1, 27)]),
        spec(4, .cafeTable, home: [Vec2(0, -20)], ball: Vec2(0, -8), away: [Vec2(-4, 43.5), Vec2(8, 20), Vec2(-10, 10)]),
        spec(5, .schoolyard, home: [Vec2(10, 4), Vec2(-14, 8)], ball: Vec2(2, 22),
             away: [Vec2(-6, 43.5), Vec2(-4, 32), Vec2(3, 32), Vec2(10, 32)]),
        spec(6, .schoolDesk, home: [Vec2(-22, 30)], ball: Vec2(-14, 34), away: [Vec2(-3, 43.5), Vec2(-4, 30)]),
        spec(7, .kitchenTable, home: [Vec2(18, 36)], ball: Vec2(13, 41), away: [Vec2(-2, 43.5)]),
        spec(8, .schoolyard, home: [Vec2(0, 4), Vec2(16, 10), Vec2(-16, 10)], ball: Vec2(0, 24),
             away: [Vec2(0, 43.5), Vec2(-12, 30), Vec2(12, 30), Vec2(-5, 36), Vec2(5, 37)]),
        spec(9, .cafeTable, home: [Vec2(24, 34)], ball: Vec2(20, 40), away: [Vec2(3, 43.5), Vec2(12, 30)]),
        spec(10, .schoolDesk, home: [Vec2(0, 14)], ball: Vec2(0, 26), away: [Vec2(0, 43.5), Vec2(-10, 36), Vec2(10, 36)]),
        spec(11, .kitchenTable, home: [Vec2(-18, -10), Vec2(6, 0), Vec2(20, 12)], ball: Vec2(4, 14),
             away: [Vec2(2, 43.5), Vec2(-6, 30), Vec2(6, 30), Vec2(12, 22), Vec2(-14, 24)]),
    ]

    private static func spec(_ i: Int, _ surface: Surface, home: [Vec2], ball: Vec2, away: [Vec2]) -> ChallengeSpec {
        ChallengeSpec(day: DayKey(year: 2000, month: 1, day: 1), flicks: flicks, surface: surface,
                      home: home, away: away, ball: ball, verified: true, puzzle: i)
    }

    /// Stars for a solved challenge: three for one flick, down to one for the last flick.
    static func stars(flicksUsed: Int) -> Int { max(1, min(3, flicks - flicksUsed + 1)) }

    /// A challenge is open when it is the first one or the previous one has at least one star.
    static func isOpen(_ i: Int, stars: [Int]) -> Bool {
        i == 0 || (stars.indices.contains(i - 1) && stars[i - 1] > 0)
    }
}
