import XCTest
#if SWIFT_PACKAGE
@testable import BottleCapCore
#else
@testable import iBottleCapSoccer
#endif

final class PredictionTests: XCTestCase {
    private let ballID = Lineup.ballID

    func testTheGuideShowsTheContactAndTheBallItSends() {
        let w = World(discs: [.cap(id: 0, side: .home, at: Vec2(0, -10)), .ball(id: ballID, at: Vec2(0, 0))], surface: .grass)
        guard let p = w.predict(0, direction: Vec2(0, 1), power: 0.6) else { return XCTFail("no prediction") }
        XCTAssertEqual(p.struckID, ballID)
        // The cap stops short of the ball's centre by the two radii.
        XCTAssertEqual(p.contact?.y ?? 0, -(Disc.capRadius + Disc.ballRadius), accuracy: 0.6)
        XCTAssertGreaterThan(p.struckPath.last?.y ?? 0, 0.5, "the ball goes on up the pitch")
        XCTAssertEqual(p.capPath.first?.y ?? 0, -10, accuracy: 1e-9)
    }

    func testTheGuideMatchesWhatReallyHappens() {
        var w = World(discs: [.cap(id: 0, side: .home, at: Vec2(-6, -20)), .ball(id: ballID, at: Vec2(3, 2)),
                              .cap(id: 10, side: .away, at: Vec2(14, 20))], surface: .grass)
        let dir = (Vec2(3, 2) - Vec2(-6, -20)).normalized
        let before = w.discs
        guard let p = w.predict(0, direction: dir, power: 0.7), let contact = p.contact else { return XCTFail("no contact") }
        // Predicting never moves the real pieces.
        XCTAssertEqual(w.discs, before)
        w.flick(0, direction: dir, power: 0.7)
        var real: Vec2?
        for _ in 0..<300 {
            for e in w.step() {
                if case .discHit(let a, let b, _, _) = e, a == 0 || b == 0, real == nil { real = w.disc(0)?.pos }
            }
            if real != nil { break }
        }
        XCTAssertEqual(real?.x ?? 99, contact.x, accuracy: 1e-9)
        XCTAssertEqual(real?.y ?? 99, contact.y, accuracy: 1e-9)
    }

    func testAFlickIntoEmptySpaceHasNoContact() {
        let w = World(discs: [.cap(id: 0, side: .home, at: .zero)], surface: .grass)
        let p = w.predict(0, direction: Vec2(1, 0), power: 0.3)
        XCTAssertNil(p?.contact)
        XCTAssertNil(p?.struckID)
        XCTAssertGreaterThan(p?.capPath.count ?? 0, 3)
        XCTAssertGreaterThan(p?.capPath.last?.x ?? 0, 1)
    }
}
