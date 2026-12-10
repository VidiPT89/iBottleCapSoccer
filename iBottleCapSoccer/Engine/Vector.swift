import Foundation

/// A 2D vector in pitch units. The pitch is 60 units wide and 96 units long, origin at the centre spot.
struct Vec2: Codable, Equatable, Hashable, Sendable {
    var x: Double
    var y: Double

    init(_ x: Double, _ y: Double) {
        self.x = x
        self.y = y
    }

    static let zero = Vec2(0, 0)

    static func + (a: Vec2, b: Vec2) -> Vec2 { Vec2(a.x + b.x, a.y + b.y) }
    static func - (a: Vec2, b: Vec2) -> Vec2 { Vec2(a.x - b.x, a.y - b.y) }
    static func * (a: Vec2, s: Double) -> Vec2 { Vec2(a.x * s, a.y * s) }
    static func * (s: Double, a: Vec2) -> Vec2 { Vec2(a.x * s, a.y * s) }
    static func / (a: Vec2, s: Double) -> Vec2 { Vec2(a.x / s, a.y / s) }
    static prefix func - (a: Vec2) -> Vec2 { Vec2(-a.x, -a.y) }
    static func += (a: inout Vec2, b: Vec2) { a = a + b }
    static func -= (a: inout Vec2, b: Vec2) { a = a - b }

    func dot(_ o: Vec2) -> Double { x * o.x + y * o.y }
    func cross(_ o: Vec2) -> Double { x * o.y - y * o.x }
    var lengthSquared: Double { x * x + y * y }
    var length: Double { lengthSquared.squareRoot() }
    var perpendicular: Vec2 { Vec2(-y, x) }

    var normalized: Vec2 {
        let l = length
        return l > 1e-9 ? self / l : .zero
    }

    var angle: Double { atan2(y, x) }

    static func fromAngle(_ a: Double) -> Vec2 { Vec2(cos(a), sin(a)) }

    func distance(to o: Vec2) -> Double { (self - o).length }

    func rotated(by a: Double) -> Vec2 {
        let c = cos(a), s = sin(a)
        return Vec2(x * c - y * s, x * s + y * c)
    }
}

extension Double {
    func clamped(_ lo: Double, _ hi: Double) -> Double { Swift.min(Swift.max(self, lo), hi) }
}

/// Closest point to `p` on the segment `a`–`b`.
func closestPoint(on a: Vec2, _ b: Vec2, to p: Vec2) -> Vec2 {
    let ab = b - a
    let lenSq = ab.lengthSquared
    guard lenSq > 1e-12 else { return a }
    let t = ((p - a).dot(ab) / lenSq).clamped(0, 1)
    return a + ab * t
}

/// Whether the segments p1–p2 and q1–q2 intersect (touching counts).
func segmentsIntersect(_ p1: Vec2, _ p2: Vec2, _ q1: Vec2, _ q2: Vec2) -> Bool {
    let r = p2 - p1
    let s = q2 - q1
    let denom = r.cross(s)
    if abs(denom) < 1e-12 { return false }
    let t = (q1 - p1).cross(s) / denom
    let u = (q1 - p1).cross(r) / denom
    return t >= 0 && t <= 1 && u >= 0 && u <= 1
}
