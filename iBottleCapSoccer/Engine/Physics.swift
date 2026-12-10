import Foundation

enum Side: Int, Codable, CaseIterable, Sendable {
    /// Defends the bottom goal and attacks upwards.
    case home = 0
    /// Defends the top goal and attacks downwards.
    case away = 1

    var other: Side { self == .home ? .away : .home }

    /// +1 when this side attacks towards positive y.
    var attackDirection: Double { self == .home ? 1 : -1 }
}

/// Which goal mouth: the bottom one belongs to `.home`, the top one to `.away`.
typealias GoalOwner = Side

struct Disc: Codable, Equatable, Sendable {
    enum Kind: String, Codable, Sendable { case cap, ball }

    var id: Int
    var kind: Kind
    var side: Side?
    var isKeeper: Bool
    var pos: Vec2
    var vel: Vec2 = .zero
    var radius: Double
    var mass: Double
    /// Visual rotation in radians.
    var angle: Double = 0
    var spin: Double = 0
    /// Lateral acceleration from an off-centre hit; makes the ball bend slightly.
    var curl: Double = 0

    static let capRadius = 3.0
    static let ballRadius = 1.8
    static let capMass = 1.0
    static let ballMass = 0.42

    static func cap(id: Int, side: Side, keeper: Bool = false, at pos: Vec2) -> Disc {
        Disc(id: id, kind: .cap, side: side, isKeeper: keeper, pos: pos, radius: capRadius, mass: capMass)
    }

    static func ball(id: Int, at pos: Vec2) -> Disc {
        Disc(id: id, kind: .ball, side: nil, isKeeper: false, pos: pos, radius: ballRadius, mass: ballMass)
    }

    var speed: Double { vel.length }
}

struct Segment: Codable, Equatable, Sendable {
    var a: Vec2
    var b: Vec2
    /// Goal-mouth lines stop caps from wandering into the net while letting the ball through.
    var capsOnly = false
}

struct Post: Codable, Equatable, Sendable {
    var center: Vec2
    var radius: Double
}

/// Pitch geometry: boards, the two goal boxes and the four posts.
struct Arena: Codable, Equatable, Sendable {
    static let halfWidth = 30.0
    static let halfLength = 48.0
    static let goalHalfWidth = 8.5
    static let goalDepth = 5.0
    static let postRadius = 0.75
    static let penaltySpotDistance = 14.0
    static let centreCircleRadius = 9.0

    var segments: [Segment]
    var posts: [Post]
    var capsCanEnterGoals: Bool

    init(capsCanEnterGoals: Bool = false) {
        self.capsCanEnterGoals = capsCanEnterGoals
        let w = Arena.halfWidth, l = Arena.halfLength, g = Arena.goalHalfWidth, d = Arena.goalDepth
        var s: [Segment] = []
        for sign in [-1.0, 1.0] {
            let y = l * sign
            let back = (l + d) * sign
            s.append(Segment(a: Vec2(-w, y), b: Vec2(-g, y)))
            s.append(Segment(a: Vec2(g, y), b: Vec2(w, y)))
            s.append(Segment(a: Vec2(-g, y), b: Vec2(-g, back)))
            s.append(Segment(a: Vec2(-g, back), b: Vec2(g, back)))
            s.append(Segment(a: Vec2(g, back), b: Vec2(g, y)))
            if !capsCanEnterGoals {
                s.append(Segment(a: Vec2(-g, y), b: Vec2(g, y), capsOnly: true))
            }
        }
        s.append(Segment(a: Vec2(-w, -l), b: Vec2(-w, l)))
        s.append(Segment(a: Vec2(w, -l), b: Vec2(w, l)))
        segments = s
        posts = [-1.0, 1.0].flatMap { sy in
            [-1.0, 1.0].map { sx in Post(center: Vec2(g * sx, l * sy), radius: Arena.postRadius) }
        }
    }

    /// The goal a point lies in, if it is past a goal line and between the posts.
    static func goal(containing p: Vec2) -> GoalOwner? {
        guard abs(p.x) < goalHalfWidth else { return nil }
        if p.y > halfLength { return .away }
        if p.y < -halfLength { return .home }
        return nil
    }
}

enum PhysicsEvent: Equatable, Sendable {
    case discHit(a: Int, b: Int, speed: Double, at: Vec2)
    case boardHit(id: Int, speed: Double, at: Vec2)
    case postHit(id: Int, speed: Double, at: Vec2)
    /// The centre of a disc crossed a goal line between the posts.
    case crossedGoalLine(id: Int, goal: GoalOwner, speed: Double)
}

/// Deterministic fixed-step simulation. A value type, so the rival can copy it and try flicks ahead.
struct World: Codable, Equatable, Sendable {
    static let stepsPerSecond = 120.0
    static let dt = 1.0 / stepsPerSecond
    static let maxFlickSpeed = 118.0
    static let restSpeed = 0.6

    var discs: [Disc]
    var arena: Arena
    var surface: Surface
    /// When set, every disc is slowed down quickly; used to end a turn that runs too long.
    var forcedStop = false

    init(discs: [Disc], arena: Arena = Arena(), surface: Surface) {
        self.discs = discs
        self.arena = arena
        self.surface = surface
    }

    var isSettled: Bool { discs.allSatisfy { $0.vel == .zero } }

    func index(of id: Int) -> Int? { discs.firstIndex { $0.id == id } }

    func disc(_ id: Int) -> Disc? { discs.first { $0.id == id } }

    var ball: Disc? { discs.first { $0.kind == .ball } }

    /// Launches a disc. `power` runs from 0 to 1.
    mutating func flick(_ id: Int, direction: Vec2, power: Double) {
        guard let i = index(of: id) else { return }
        let p = power.clamped(0, 1)
        discs[i].vel = direction.normalized * (p * World.maxFlickSpeed)
        discs[i].spin = (direction.x >= 0 ? 1 : -1) * (4 + 10 * p)
        forcedStop = false
    }

    @discardableResult
    mutating func step() -> [PhysicsEvent] {
        var events: [PhysicsEvent] = []
        let dt = World.dt
        var maxTravel = 0.0
        for i in discs.indices {
            World.applyFriction(&discs[i], surface: surface, forcedStop: forcedStop, dt: dt)
            maxTravel = max(maxTravel, discs[i].speed * dt)
        }
        // Sub-steps keep fast discs from tunnelling through each other or the boards.
        let minRadius = Disc.ballRadius
        let subSteps = max(1, Int((maxTravel / (minRadius * 0.4)).rounded(.up)))
        let h = dt / Double(subSteps)
        for _ in 0..<subSteps {
            var previous: [Vec2] = []
            previous.reserveCapacity(discs.count)
            for i in discs.indices {
                previous.append(discs[i].pos)
                discs[i].pos += discs[i].vel * h
            }
            resolveDiscs(&events)
            resolveArena(&events)
            for i in discs.indices {
                if let goal = crossing(from: previous[i], to: discs[i].pos) {
                    events.append(.crossedGoalLine(id: discs[i].id, goal: goal, speed: discs[i].speed))
                }
            }
        }
        for i in discs.indices {
            discs[i].angle += discs[i].spin * dt
        }
        return events
    }

    private static func applyFriction(_ d: inout Disc, surface: Surface, forcedStop: Bool, dt: Double) {
        let speed = d.speed
        guard speed > 0 else {
            d.spin *= 0.9
            if abs(d.spin) < 0.01 { d.spin = 0 }
            return
        }
        if d.curl != 0 {
            let dir = d.vel / speed
            d.vel += dir.perpendicular * (d.curl * dt)
            d.curl *= exp(-2.2 * dt)
            if abs(d.curl) < 0.05 { d.curl = 0 }
        }
        var decel = surface.capDeceleration
        if d.kind == .ball { decel *= surface.ballDecelerationFactor }
        var newSpeed = speed - decel * dt - speed * 0.22 * dt
        if forcedStop { newSpeed = min(newSpeed, speed * 0.9) }
        if newSpeed < World.restSpeed * 0.5 {
            d.vel = .zero
            d.curl = 0
            return
        }
        d.vel = d.vel * (newSpeed / speed)
        d.spin *= exp(-1.6 * dt)
    }

    private mutating func resolveDiscs(_ events: inout [PhysicsEvent]) {
        let e = surface.discRestitution
        let n = discs.count
        guard n > 1 else { return }
        for i in 0..<(n - 1) {
            for j in (i + 1)..<n {
                let delta = discs[j].pos - discs[i].pos
                let minDist = discs[i].radius + discs[j].radius
                let distSq = delta.lengthSquared
                guard distSq < minDist * minDist else { continue }
                let dist = distSq.squareRoot()
                let normal = dist > 1e-9 ? delta / dist : Vec2(0, 1)
                let invI = 1 / discs[i].mass, invJ = 1 / discs[j].mass
                let overlap = minDist - dist
                let share = overlap / (invI + invJ)
                discs[i].pos -= normal * (share * invI)
                discs[j].pos += normal * (share * invJ)

                let relative = discs[j].vel - discs[i].vel
                let vn = relative.dot(normal)
                guard vn < 0 else { continue }
                let impulse = -(1 + e) * vn / (invI + invJ)
                discs[i].vel -= normal * (impulse * invI)
                discs[j].vel += normal * (impulse * invJ)

                // An off-centre contact gives the ball a little curl and both discs some spin.
                let tangential = relative.cross(normal)
                let curl = (tangential * 0.35).clamped(-26, 26)
                if discs[i].kind == .ball { discs[i].curl -= curl }
                if discs[j].kind == .ball { discs[j].curl += curl }
                discs[i].spin += tangential * 0.12
                discs[j].spin -= tangential * 0.12

                let contact = discs[i].pos + normal * discs[i].radius
                events.append(.discHit(a: discs[i].id, b: discs[j].id, speed: -vn, at: contact))
            }
        }
    }

    private mutating func resolveArena(_ events: inout [PhysicsEvent]) {
        let e = surface.boardRestitution
        for i in discs.indices {
            for seg in arena.segments {
                if seg.capsOnly && discs[i].kind != .cap { continue }
                let c = closestPoint(on: seg.a, seg.b, to: discs[i].pos)
                let delta = discs[i].pos - c
                let distSq = delta.lengthSquared
                let r = discs[i].radius
                guard distSq < r * r else { continue }
                let dist = distSq.squareRoot()
                let normal: Vec2
                if dist > 1e-9 {
                    normal = delta / dist
                } else {
                    normal = (seg.b - seg.a).perpendicular.normalized
                }
                discs[i].pos = c + normal * r
                let vn = discs[i].vel.dot(normal)
                if vn < 0 {
                    discs[i].vel -= normal * ((1 + e) * vn)
                    discs[i].spin *= -0.6
                    events.append(.boardHit(id: discs[i].id, speed: -vn, at: c))
                }
            }
            for post in arena.posts {
                let delta = discs[i].pos - post.center
                let minDist = discs[i].radius + post.radius
                let distSq = delta.lengthSquared
                guard distSq < minDist * minDist else { continue }
                let dist = distSq.squareRoot()
                let normal = dist > 1e-9 ? delta / dist : Vec2(0, 1)
                discs[i].pos = post.center + normal * minDist
                let vn = discs[i].vel.dot(normal)
                if vn < 0 {
                    discs[i].vel -= normal * ((1 + e) * vn)
                    events.append(.postHit(id: discs[i].id, speed: -vn, at: post.center + normal * post.radius))
                }
            }
        }
    }

    private func crossing(from a: Vec2, to b: Vec2) -> GoalOwner? {
        let l = Arena.halfLength
        if a.y <= l && b.y > l {
            let t = (l - a.y) / (b.y - a.y)
            let x = a.x + (b.x - a.x) * t
            if abs(x) < Arena.goalHalfWidth { return .away }
        }
        if a.y >= -l && b.y < -l {
            let t = (-l - a.y) / (b.y - a.y)
            let x = a.x + (b.x - a.x) * t
            if abs(x) < Arena.goalHalfWidth { return .home }
        }
        return nil
    }
}
