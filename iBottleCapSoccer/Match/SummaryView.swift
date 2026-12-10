import SwiftUI

/// The end-of-game card: result, goals, best shot and the caps it unlocked.
struct SummaryView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let controller: MatchController
    let summary: MatchSummary
    let onAgain: () -> Void
    let onNext: (() -> Void)?
    let onExit: () -> Void
    @State private var shown = false

    private var exitLabel: String {
        switch controller.launch.mode {
        case .cup: return app.t(.cup)
        case .league: return app.t(.modeLeague)
        case .puzzles: return app.t(.modePuzzles)
        default: return app.t(.homeScreen)
        }
    }

    var body: some View {
        ZStack {
            Color.black.opacity(0.55).ignoresSafeArea()
            ScrollView {
                VStack(spacing: 18) {
                    Image(systemName: summary.playerWon ? "trophy.fill" : "flag.checkered")
                        .font(.system(size: 46, weight: .bold))
                        .foregroundStyle(summary.playerWon ? Palette.amber : Palette.muted)
                        .scaleEffect(shown ? 1 : 0.3)
                        .rotationEffect(.degrees(shown || reduceMotion ? 0 : -30))
                    VStack(spacing: 4) {
                        Text(summary.title)
                            .font(.rounded(.largeTitle))
                            .foregroundStyle(Palette.ink)
                            .multilineTextAlignment(.center)
                            .accessibilityIdentifier("summaryTitle")
                        if let subtitle = summary.subtitle {
                            Text(subtitle).font(.rounded(.headline, weight: .semibold)).foregroundStyle(Palette.muted)
                        }
                        if let stars = summary.stars {
                            HStack(spacing: 6) {
                                ForEach(0..<3, id: \.self) { i in
                                    Image(systemName: i < stars ? "star.fill" : "star")
                                        .font(.system(size: 30, weight: .bold))
                                        .foregroundStyle(i < stars ? Palette.amber : Palette.muted)
                                        .scaleEffect(shown ? 1 : 0.2)
                                        .animation(.spring(response: 0.45, dampingFraction: 0.5).delay(0.3 + Double(i) * 0.15), value: shown)
                                }
                            }
                            .padding(.top, 6)
                            .accessibilityElement(children: .ignore)
                            .accessibilityLabel(app.f(.puzzleStarsEarned, stars))
                        }
                    }
                    if !summary.isDaily && controller.launch.mode != .training {
                        HStack(spacing: 18) {
                            side(.home, score: summary.homeScore)
                            Text("–").font(.rounded(.largeTitle)).foregroundStyle(Palette.muted)
                            side(.away, score: summary.awayScore)
                        }
                        .staggeredEntrance(1, visible: shown, reduceMotion: reduceMotion)
                    }
                    if summary.bestShotKmh > 0 || summary.flicks > 0 {
                        HStack(spacing: 12) {
                            stat(app.t(.bestShot), app.f(.speedKmh, summary.bestShotKmh), "bolt.fill")
                            stat(app.t(.flicksStat), "\(summary.flicks)", "hand.point.up.left.fill")
                        }
                        .staggeredEntrance(2, visible: shown, reduceMotion: reduceMotion)
                    }
                    if !summary.newCaps.isEmpty {
                        VStack(spacing: 10) {
                            Text(app.t(.newCaps)).font(.rounded(.headline)).foregroundStyle(Palette.ink)
                            HStack(spacing: 12) {
                                ForEach(Array(summary.newCaps.enumerated()), id: \.offset) { i, id in
                                    if let cap = Catalog.cap(id) {
                                        CapView(design: cap, size: 54)
                                            .scaleEffect(shown ? 1 : 0.1)
                                            .animation(.spring(response: 0.5, dampingFraction: 0.5).delay(0.4 + Double(i) * 0.12), value: shown)
                                            .accessibilityLabel(Strings.capName(id, app.language))
                                    }
                                }
                            }
                        }
                        .staggeredEntrance(3, visible: shown, reduceMotion: reduceMotion)
                    }
                    VStack(spacing: 10) {
                        if let onNext {
                            PrimaryButton(title: summary.nextLabel ?? app.t(.nextRound), systemImage: "arrow.right.circle.fill", action: onNext)
                                .accessibilityIdentifier("nextButton")
                        } else if summary.canPlayAgain {
                            PrimaryButton(title: app.t(summary.isDaily && !summary.playerWon ? .tryAgain : .playAgain),
                                          systemImage: "arrow.counterclockwise", action: onAgain)
                                .accessibilityIdentifier("playAgainButton")
                        }
                        if onNext == nil && !summary.canPlayAgain {
                            PrimaryButton(title: exitLabel, systemImage: "arrow.right.circle.fill", action: onExit)
                                .accessibilityIdentifier("summaryHomeButton")
                        } else {
                            Button {
                                app.tap()
                                onExit()
                            } label: {
                                Text(exitLabel)
                                    .font(.rounded(.headline))
                                    .foregroundStyle(Palette.ink)
                                    .frame(maxWidth: .infinity, minHeight: 52)
                                    .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Palette.background))
                            }
                            .buttonStyle(SpringPress())
                            .accessibilityIdentifier("summaryHomeButton")
                        }
                    }
                    .staggeredEntrance(4, visible: shown, reduceMotion: reduceMotion)
                }
                .frame(maxWidth: 420)
                .card(padding: 24)
                .padding(24)
                .frame(maxWidth: .infinity)
            }
            .scrollBounceBehavior(.basedOnSize)
            .frame(maxHeight: .infinity)
        }
        .onAppear {
            withAnimation(.spring(response: 0.6, dampingFraction: 0.6)) { shown = true }
        }
    }

    private func side(_ side: Side, score: Int) -> some View {
        VStack(spacing: 6) {
            CapView(design: controller.design(for: side), size: 52)
            Text("\(score)")
                .font(.system(size: 44, weight: .black, design: .rounded))
                .foregroundStyle(Palette.ink)
                .contentTransition(.numericText())
            Text(controller.name(for: side))
                .font(.rounded(.caption, weight: .semibold))
                .foregroundStyle(Palette.muted)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: 120)
        .accessibilityElement(children: .combine)
    }

    private func stat(_ title: String, _ value: String, _ icon: String) -> some View {
        VStack(spacing: 4) {
            Image(systemName: icon).foregroundStyle(Palette.accent)
            Text(value).font(.rounded(.title3)).foregroundStyle(Palette.ink)
            Text(title).font(.rounded(.caption, weight: .medium)).foregroundStyle(Palette.muted)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Palette.background))
        .accessibilityElement(children: .combine)
    }
}

/// A bottle opening with a "psst" and the new cap jumping out.
struct UnlockView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let design: CapDesign
    let onDone: () -> Void
    @State private var stage = 0

    var body: some View {
        ZStack {
            Color.black.opacity(0.75).ignoresSafeArea()
                .onTapGesture(perform: onDone)
            VStack(spacing: 22) {
                Text(app.t(.newCapTitle))
                    .font(.rounded(.largeTitle))
                    .foregroundStyle(.white)
                    .opacity(stage >= 2 ? 1 : 0)
                ZStack(alignment: .top) {
                    BottleShape()
                        .fill(LinearGradient(colors: [Color(red: 0.2, green: 0.45, blue: 0.3).opacity(0.9),
                                                      Color(red: 0.08, green: 0.22, blue: 0.14)],
                                             startPoint: .leading, endPoint: .trailing))
                        .overlay(BottleShape().stroke(.white.opacity(0.25), lineWidth: 2))
                        .frame(width: 110, height: 240)
                        .offset(y: 120)
                        .opacity(stage >= 2 ? 0.25 : 1)
                    CapView(design: design, size: stage >= 2 ? 150 : 58)
                        .rotationEffect(.degrees(stage >= 1 && !reduceMotion ? 720 : 0))
                        .offset(y: stage >= 1 ? -40 : 96)
                }
                .frame(height: 300)
                VStack(spacing: 6) {
                    Text(Strings.capName(design.id, app.language))
                        .font(.rounded(.title))
                        .foregroundStyle(.white)
                    Tag(text: Strings.rarity(design.rarity, app.language), color: design.isGolden ? .yellow : .orange)
                }
                .opacity(stage >= 2 ? 1 : 0)
                Button(app.t(.close), action: onDone)
                    .font(.rounded(.headline))
                    .foregroundStyle(Palette.onAccent)
                    .padding(.horizontal, 30)
                    .frame(minHeight: 50)
                    .background(Capsule().fill(Palette.accent))
                    .opacity(stage >= 2 ? 1 : 0)
                    .accessibilityIdentifier("unlockClose")
            }
        }
        .accessibilityElement(children: .contain)
        .onAppear {
            withAnimation(.spring(response: 0.55, dampingFraction: 0.55).delay(0.25)) { stage = 1 }
            withAnimation(.spring(response: 0.6, dampingFraction: 0.7).delay(0.85)) { stage = 2 }
            app.haptics.goal()
        }
    }
}

private struct BottleShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let w = rect.width, h = rect.height
        let neck = w * 0.32
        p.move(to: CGPoint(x: rect.midX - neck / 2, y: 0))
        p.addLine(to: CGPoint(x: rect.midX + neck / 2, y: 0))
        p.addLine(to: CGPoint(x: rect.midX + neck / 2, y: h * 0.28))
        p.addQuadCurve(to: CGPoint(x: w, y: h * 0.5), control: CGPoint(x: w, y: h * 0.32))
        p.addLine(to: CGPoint(x: w, y: h))
        p.addLine(to: CGPoint(x: 0, y: h))
        p.addLine(to: CGPoint(x: 0, y: h * 0.5))
        p.addQuadCurve(to: CGPoint(x: rect.midX - neck / 2, y: h * 0.28), control: CGPoint(x: 0, y: h * 0.32))
        p.closeSubpath()
        return p
    }
}
