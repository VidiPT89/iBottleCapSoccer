import SwiftUI

/// The home screen's living backdrop: a blurred pitch where caps keep playing slowly,
/// driven by the real engine. With Reduce Motion it is a still frame.
struct LiveBackground: View {
    @Environment(AppModel.self) private var app
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var scheme
    @State private var demo = DemoPitch()

    var body: some View {
        Group {
            if reduceMotion {
                canvas(date: .distantPast)
            } else {
                TimelineView(.animation) { context in
                    canvas(date: context.date)
                }
            }
        }
        .blur(radius: 2.5)
        .overlay(scheme == .dark ? Color.black.opacity(0.35) : Color.white.opacity(0.08))
    }

    private func canvas(date: Date) -> some View {
        let home = app.playerCap
        let away = Catalog.team("roosters").capDesign
        return Canvas { ctx, size in
            if date != .distantPast { demo.advance(to: date) }
            let layout = PitchLayout(center: CGPoint(x: size.width / 2, y: size.height * 0.62),
                                     scale: max(size.width / 52, size.height / 70))
            ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(Color(red: 0.16, green: 0.45, blue: 0.22)))
            for i in 0..<10 {
                let stripe = CGRect(x: 0, y: CGFloat(i) * size.height / 10, width: size.width, height: size.height / 20)
                ctx.fill(Path(stripe), with: .color(.white.opacity(0.035)))
            }
            func pt(_ v: Vec2) -> CGPoint {
                let p = layout.point(v)
                return CGPoint(x: p.x, y: size.height - p.y)
            }
            var lines = Path()
            let r = layout.length(Arena.centreCircleRadius)
            let c = pt(.zero)
            lines.addEllipse(in: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2))
            lines.move(to: pt(Vec2(-Arena.halfWidth, 0)))
            lines.addLine(to: pt(Vec2(Arena.halfWidth, 0)))
            ctx.stroke(lines, with: .color(.white.opacity(0.55)), lineWidth: 2)
            let homeImage = ctx.resolve(Image(uiImage: CapImages.cap(home, size: 64)))
            let awayImage = ctx.resolve(Image(uiImage: CapImages.cap(away, size: 64)))
            let ballImage = ctx.resolve(Image(uiImage: CapImages.ball(size: 40)))
            for d in demo.world.discs {
                let p = pt(d.pos)
                let s = layout.length(d.radius * 2)
                let rect = CGRect(x: p.x - s / 2, y: p.y - s / 2, width: s, height: s)
                var piece = ctx
                piece.translateBy(x: p.x, y: p.y)
                piece.rotate(by: .radians(-d.angle))
                piece.translateBy(x: -p.x, y: -p.y)
                let image = d.kind == .ball ? ballImage : (d.side == .home ? homeImage : awayImage)
                ctx.fill(Path(ellipseIn: rect.offsetBy(dx: s * 0.1, dy: s * 0.14)), with: .color(.black.opacity(0.3)))
                piece.draw(image, in: rect)
            }
        }
    }
}

/// A small looping match: every few seconds a random cap flicks towards the ball.
@MainActor
private final class DemoPitch {
    private(set) var world: World
    private var rng = SeededRandom(seed: 2024)
    private var last: Date?
    private var accumulator = 0.0
    private var nextFlick = 0.8
    private var elapsed = 0.0

    init() {
        world = World(discs: Lineup.kickoff(home: .f122, away: .f131, kickingOff: .home), surface: .schoolDesk)
    }

    func advance(to date: Date) {
        defer { last = date }
        guard let last else { return }
        let dt = min(date.timeIntervalSince(last), 0.05) * 0.6
        elapsed += dt
        accumulator += dt
        while accumulator >= World.dt {
            world.step()
            accumulator -= World.dt
        }
        if elapsed >= nextFlick {
            nextFlick = elapsed + 2.4
            flick()
        }
        if elapsed > 40 {
            world = World(discs: Lineup.kickoff(home: .f122, away: .f131, kickingOff: .home), surface: .schoolDesk)
            elapsed = 0
            nextFlick = 0.8
        }
    }

    private func flick() {
        guard let ball = world.ball else { return }
        let caps = world.discs.filter { $0.kind == .cap }
        guard !caps.isEmpty else { return }
        let nearest = caps.sorted { $0.pos.distance(to: ball.pos) < $1.pos.distance(to: ball.pos) }
        let cap = nearest[rng.int(min(3, nearest.count))]
        let dir = (ball.pos - cap.pos).rotated(by: rng.jitter(0.2))
        world.flick(cap.id, direction: dir, power: rng.range(0.35, 0.7))
    }
}
