import SwiftUI

/// The short opening: a cap flicks the ball into a chalk goal, the name is chalked in and the
/// credits appear. It leaves on its own after about three seconds, or on a tap.
struct SplashView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let onFinish: () -> Void

    @State private var goalDrawn: CGFloat = 0
    @State private var capX: CGFloat = -1.3
    @State private var capSpin: Double = 0
    @State private var ballX: CGFloat = 0
    @State private var spark = false
    @State private var netShake = false
    @State private var title: CGFloat = 0
    @State private var credits = 0
    @State private var finished = false

    private let introCap = CapDesign(id: "intro", motif: .star, base: 0xD9541E, ink: 0xFFF1DC, rarity: .common, condition: .starter)

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let stageWidth = min(w - 48, 420)
            ZStack {
                Palette.launch.ignoresSafeArea()
                RadialGradient(colors: [Color(red: 0.85, green: 0.33, blue: 0.12).opacity(0.18), .clear],
                               center: .center, startRadius: 10, endRadius: 360)
                    .ignoresSafeArea()
                VStack(spacing: 26) {
                    Spacer()
                    ZStack {
                        ChalkGoal()
                            .trim(from: 0, to: goalDrawn)
                            .stroke(Color.white.opacity(0.85), style: StrokeStyle(lineWidth: 3.5, lineCap: .round, lineJoin: .round))
                            .frame(width: 54, height: 90)
                            .offset(x: stageWidth / 2 - 30, y: netShake ? 2 : 0)
                        Circle()
                            .fill(RadialGradient(colors: [.white, .yellow.opacity(0.6), .clear], center: .center, startRadius: 0, endRadius: 40))
                            .frame(width: 80, height: 80)
                            .offset(x: stageWidth / 2 - 30)
                            .opacity(spark ? 1 : 0)
                            .scaleEffect(spark ? 1.2 : 0.2)
                        Image(uiImage: CapImages.ball(size: 44))
                            .resizable()
                            .frame(width: 22, height: 22)
                            .offset(x: ballX * stageWidth / 2)
                        Image(uiImage: CapImages.cap(introCap, size: 112))
                            .resizable()
                            .frame(width: 56, height: 56)
                            .rotationEffect(.degrees(capSpin))
                            .offset(x: capX * stageWidth / 2)
                    }
                    .frame(width: stageWidth, height: 110)

                    Text("iBottleCapSoccer")
                        .font(.system(size: min(44, w / 11), weight: .heavy, design: .rounded))
                        .lineLimit(1)
                        .fixedSize()
                        .foregroundStyle(Color.white)
                        .overlay(ChalkGrain().blendMode(.destinationOut))
                        .compositingGroup()
                        .mask(alignment: .leading) {
                            GeometryReader { g in
                                Rectangle().frame(width: g.size.width * title)
                            }
                        }
                        .shadow(color: .white.opacity(0.25), radius: 6)
                        .accessibilityAddTraits(.isHeader)
                    Spacer()
                    VStack(spacing: 6) {
                        Text(Credits.developer)
                            .font(.system(.subheadline, design: .rounded, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.92))
                            .opacity(credits >= 1 ? 1 : 0)
                            .accessibilityIdentifier("introDeveloper")
                        Text(Credits.website)
                            .font(.system(.footnote, design: .rounded, weight: .medium))
                            .foregroundStyle(Color(red: 0.98, green: 0.6, blue: 0.3))
                            .opacity(credits >= 2 ? 1 : 0)
                            .accessibilityIdentifier("introSite")
                        Text(Credits.github)
                            .font(.system(.footnote, design: .rounded, weight: .medium))
                            .foregroundStyle(Color(red: 0.98, green: 0.75, blue: 0.3))
                            .opacity(credits >= 3 ? 1 : 0)
                            .accessibilityIdentifier("introGithub")
                    }
                    .padding(.bottom, 36)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture(perform: finish)
        .accessibilityElement(children: .contain)
        .accessibilityAction(named: app.t(.a11ySkipIntro), finish)
        .accessibilityIdentifier("intro")
        .task { await run() }
    }

    private func finish() {
        guard !finished else { return }
        finished = true
        onFinish()
    }

    private func pause(_ seconds: Double) async {
        try? await Task.sleep(for: .seconds(seconds))
    }

    private func run() async {
        if reduceMotion {
            goalDrawn = 1
            capX = -0.25
            ballX = 0.6
            title = 1
            credits = 3
            await pause(1.5)
            finish()
            return
        }
        withAnimation(.easeOut(duration: 0.55)) { goalDrawn = 1 }
        withAnimation(.easeOut(duration: 0.7)) {
            capX = -0.12
            capSpin = 540
        }
        await pause(0.68)
        app.audio.play(.clinkHard, gain: 0.9)
        app.haptics.impact(speed: 80)
        withAnimation(.easeOut(duration: 0.5)) {
            ballX = 0.82
            capX = -0.02
            capSpin = 620
        }
        await pause(0.45)
        app.audio.play(.clinkMid, gain: 0.7)
        withAnimation(.easeOut(duration: 0.18)) { spark = true }
        withAnimation(.spring(response: 0.18, dampingFraction: 0.25)) { netShake = true }
        withAnimation(.easeInOut(duration: 0.8)) { title = 1 }
        await pause(0.2)
        withAnimation(.easeIn(duration: 0.35)) { spark = false }
        netShake = false
        await pause(0.4)
        for i in 1...3 {
            withAnimation(.easeOut(duration: 0.35)) { credits = i }
            await pause(0.22)
        }
        await pause(0.7)
        finish()
    }
}

/// A goal drawn in chalk: two posts and a back line.
private struct ChalkGoal: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.minX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.minY + 2))
        p.addLine(to: CGPoint(x: rect.maxX - 1, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX + 1, y: rect.maxY - 1))
        return p
    }
}

/// Speckles that eat into the title so it reads as chalk.
private struct ChalkGrain: View {
    var body: some View {
        Canvas { ctx, size in
            var rng = SeededRandom(seed: 7)
            for _ in 0..<Int(size.width * size.height / 26) {
                let x = rng.range(0, Double(size.width)), y = rng.range(0, Double(size.height))
                let d = rng.range(0.6, 1.8)
                ctx.fill(Path(ellipseIn: CGRect(x: x, y: y, width: d, height: d)), with: .color(.black.opacity(rng.range(0.3, 0.9))))
            }
        }
        .allowsHitTesting(false)
    }
}
