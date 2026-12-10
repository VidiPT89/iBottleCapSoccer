import SwiftUI

/// The twelve fixed challenges, each with a small drawing of its layout and the stars won.
struct PuzzlesView: View {
    @Environment(AppModel.self) private var app
    @Environment(Navigator.self) private var nav
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.horizontalSizeClass) private var sizeClass
    @State private var visible = false

    var body: some View {
        let stars = app.save.puzzleStars
        ZStack {
            ScreenBackground()
            ScrollView {
                VStack(spacing: 18) {
                    progress(stars)
                    LazyVGrid(columns: columns, spacing: 14) {
                        ForEach(0..<Puzzles.count, id: \.self) { i in
                            tile(i, stars: stars)
                                .staggeredEntrance(i, visible: visible, reduceMotion: reduceMotion)
                        }
                    }
                }
                .frame(maxWidth: 720)
                .padding(20)
                .frame(maxWidth: .infinity)
            }
        }
        .screenTitle(app.t(.modePuzzles))
        .onAppear { visible = true }
    }

    private var columns: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: 14), count: sizeClass == .regular ? 4 : 3)
    }

    private func progress(_ stars: [Int]) -> some View {
        let total = stars.reduce(0, +), maximum = Puzzles.count * 3
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: "star.fill").foregroundStyle(Palette.amber)
                Text(app.f(.puzzleStarsTotal, total, maximum))
                    .font(.rounded(.headline))
                    .foregroundStyle(Palette.ink)
                    .contentTransition(.numericText())
                Spacer()
            }
            ProgressView(value: Double(total), total: Double(maximum))
                .tint(Palette.amber)
        }
        .card(padding: 14)
        .accessibilityElement(children: .combine)
    }

    private func tile(_ i: Int, stars: [Int]) -> some View {
        let open = Puzzles.isOpen(i, stars: stars)
        let earned = stars.indices.contains(i) ? stars[i] : 0
        let name = Strings.puzzleName(i, app.language)
        return Button {
            guard open else { return }
            app.tap()
            nav.go(.match(MatchLaunch.puzzle(i, app: app)), rulesFor: .puzzles, app: app)
        } label: {
            VStack(spacing: 8) {
                ZStack {
                    PuzzleThumbnail(spec: Puzzles.all[i])
                        .opacity(open ? 1 : 0.35)
                    if !open {
                        Image(systemName: "lock.fill")
                            .font(.rounded(.title2))
                            .foregroundStyle(.white)
                            .shadow(radius: 3)
                    }
                }
                .frame(height: 92)
                Text("\(i + 1). \(name)")
                    .font(.rounded(.caption, weight: .bold))
                    .foregroundStyle(open ? Palette.ink : Palette.muted)
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.8)
                    .frame(minHeight: 30)
                HStack(spacing: 2) {
                    ForEach(0..<3, id: \.self) { s in
                        Image(systemName: s < earned ? "star.fill" : "star")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(s < earned ? Palette.amber : Palette.muted.opacity(0.6))
                    }
                }
            }
            .frame(maxWidth: .infinity)
            .card(padding: 10)
        }
        .buttonStyle(SpringPress())
        .disabled(!open)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(app.f(.puzzleNumber, i + 1)): \(name)")
        .accessibilityValue(open ? app.f(.puzzleStarsEarned, earned) : app.t(.puzzleLocked))
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier("puzzle.\(i)")
    }
}

/// The top half of the pitch with the challenge's caps and ball.
private struct PuzzleThumbnail: View {
    let spec: ChallengeSpec

    var body: some View {
        Canvas { ctx, size in
            // Show from just below the lowest piece up to the top goal.
            let pieces = spec.home + spec.away + [spec.ball]
            let minY = min(0, (pieces.map(\.y).min() ?? 0) - 6)
            let maxY = Arena.halfLength + Arena.goalDepth
            let width = Arena.halfWidth * 2
            let scale = min(size.width / width, size.height / (maxY - minY))
            let origin = CGPoint(x: size.width / 2, y: (size.height + (maxY - minY) * scale) / 2)
            func pt(_ v: Vec2) -> CGPoint { CGPoint(x: origin.x + v.x * scale, y: origin.y - (v.y - minY) * scale) }

            let field = CGRect(x: pt(Vec2(-Arena.halfWidth, Arena.halfLength)).x, y: pt(Vec2(0, Arena.halfLength)).y,
                               width: width * scale, height: (Arena.halfLength - minY) * scale)
            ctx.fill(Path(roundedRect: field, cornerRadius: 6), with: .color(Color(red: 0.18, green: 0.47, blue: 0.27)))
            var lines = Path()
            lines.addRect(field.insetBy(dx: 2, dy: 2))
            let box = CGRect(x: pt(Vec2(-14, Arena.halfLength)).x, y: pt(Vec2(0, Arena.halfLength)).y,
                             width: 28 * scale, height: 12 * scale)
            lines.addRect(box)
            ctx.stroke(lines, with: .color(.white.opacity(0.55)), lineWidth: 1)
            let goal = CGRect(x: pt(Vec2(-Arena.goalHalfWidth, 0)).x, y: pt(Vec2(0, maxY)).y,
                              width: Arena.goalHalfWidth * 2 * scale, height: Arena.goalDepth * scale)
            ctx.stroke(Path(goal), with: .color(.white), lineWidth: 1.5)

            func disc(_ v: Vec2, radius: Double, color: Color) {
                let c = pt(v), r = radius * scale
                ctx.fill(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2)), with: .color(color))
            }
            for p in spec.away { disc(p, radius: Disc.capRadius, color: Color(white: 0.82)) }
            for p in spec.home { disc(p, radius: Disc.capRadius, color: Palette.accent) }
            disc(spec.ball, radius: Disc.ballRadius * 1.15, color: .white)
        }
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .accessibilityHidden(true)
    }
}
