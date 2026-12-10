import SwiftUI

extension GameMode {
    /// Played alone against a still layout, with no score to show.
    var isSolo: Bool { self == .daily || self == .training || self == .puzzles }

    var icon: String {
        switch self {
        case .quick: return "bolt.fill"
        case .twoPlayers: return "person.2.fill"
        case .cup: return "trophy.fill"
        case .league: return "list.number"
        case .puzzles: return "star.circle.fill"
        case .penalties: return "figure.soccer"
        case .classic: return "circle.grid.3x3.fill"
        case .daily: return "calendar"
        case .training: return "figure.run"
        }
    }

    var tint: Color {
        switch self {
        case .quick: return Palette.accent
        case .twoPlayers: return Color(red: 0.2, green: 0.55, blue: 0.85)
        case .cup: return Palette.amber
        case .league: return Color(red: 0.13, green: 0.6, blue: 0.55)
        case .puzzles: return Color(red: 0.9, green: 0.62, blue: 0.1)
        case .penalties: return Color(red: 0.85, green: 0.3, blue: 0.3)
        case .classic: return Color(red: 0.55, green: 0.4, blue: 0.85)
        case .daily: return Palette.grass
        case .training: return Palette.muted
        }
    }
}

struct ModesView: View {
    @Environment(AppModel.self) private var app
    @Environment(Navigator.self) private var nav
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var visible = false

    var body: some View {
        ZStack {
            ScreenBackground()
            ScrollView {
                VStack(spacing: 12) {
                    ForEach(Array(GameMode.allCases.enumerated()), id: \.element) { i, mode in
                        Button {
                            app.tap()
                            open(mode)
                        } label: {
                            HStack(spacing: 14) {
                                Image(systemName: mode.icon)
                                    .font(.rounded(.title2))
                                    .foregroundStyle(mode.tint)
                                    .frame(width: 54, height: 54)
                                    .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(mode.tint.opacity(0.14)))
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(Strings.modeName(mode, app.language))
                                        .font(.rounded(.headline))
                                        .foregroundStyle(Palette.ink)
                                    Text(Strings.modeDetail(mode, app.language))
                                        .font(.rounded(.subheadline, weight: .medium))
                                        .foregroundStyle(Palette.muted)
                                }
                                Spacer(minLength: 0)
                                Image(systemName: "chevron.right").foregroundStyle(Palette.muted)
                            }
                            .card(padding: 14)
                        }
                        .buttonStyle(SpringPress(scale: 0.97))
                        .accessibilityIdentifier("mode.\(mode.rawValue)")
                        .staggeredEntrance(i, visible: visible, reduceMotion: reduceMotion)
                    }
                }
                .frame(maxWidth: 640)
                .padding(20)
                .frame(maxWidth: .infinity)
            }
        }
        .screenTitle(app.t(.modes))
        .onAppear { visible = true }
    }

    private func open(_ mode: GameMode) {
        switch mode {
        case .cup:
            nav.path.append(.cup)
        case .league:
            nav.path.append(.league)
        case .puzzles:
            nav.path.append(.puzzles)
        case .daily:
            nav.go(.match(MatchLaunch.make(mode: .daily, app: app)), rulesFor: .daily, app: app)
        default:
            nav.go(.setup(mode), rulesFor: mode, app: app)
        }
    }
}

/// A short rules card with a looping animation of the mode.
struct RulesCardView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let mode: GameMode
    let onStart: () -> Void
    @State private var animate = false

    var body: some View {
        @Bindable var model = app
        VStack(spacing: 18) {
            HStack {
                Image(systemName: mode.icon).foregroundStyle(mode.tint)
                Text(Strings.modeName(mode, app.language))
                Spacer()
                Tag(text: app.t(.rulesTitle), color: mode.tint)
            }
            .font(.rounded(.title2))
            .foregroundStyle(Palette.ink)
            RulesAnimation(mode: mode, animate: animate && !reduceMotion)
                .frame(height: 120)
                .frame(maxWidth: .infinity)
                .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Color(red: 0.16, green: 0.45, blue: 0.22)))
            ScrollView {
                Text(Strings.modeRules(mode, app.language))
                    .font(.rounded(.body, weight: .medium))
                    .foregroundStyle(Palette.ink)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            Toggle(app.t(.dontShowAgain), isOn: Binding(
                get: { app.save.hiddenRules.contains(mode) },
                set: { hide in
                    if hide { model.save.hiddenRules.insert(mode) } else { model.save.hiddenRules.remove(mode) }
                }))
                .font(.rounded(.subheadline, weight: .semibold))
                .foregroundStyle(Palette.muted)
            PrimaryButton(title: app.t(.start), systemImage: "play.fill", action: onStart)
                .accessibilityIdentifier("rulesStart")
        }
        .padding(22)
        .background(Palette.background.ignoresSafeArea())
        .onAppear { animate = true }
    }
}

/// A tiny looping demonstration: a cap pulled back and released towards the ball.
private struct RulesAnimation: View {
    let mode: GameMode
    let animate: Bool

    var body: some View {
        TimelineView(.animation(paused: !animate)) { context in
            let t = animate ? context.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 2.4) / 2.4 : 0.55
            Canvas { ctx, size in
                let mid = CGPoint(x: size.width / 2, y: size.height / 2)
                // Goal on the right.
                var goal = Path()
                goal.move(to: CGPoint(x: size.width - 30, y: mid.y - 26))
                goal.addLine(to: CGPoint(x: size.width - 14, y: mid.y - 26))
                goal.addLine(to: CGPoint(x: size.width - 14, y: mid.y + 26))
                goal.addLine(to: CGPoint(x: size.width - 30, y: mid.y + 26))
                ctx.stroke(goal, with: .color(.white), lineWidth: 3)

                let pullPhase = min(1, t / 0.45)
                let release = max(0, (t - 0.45) / 0.55)
                let capStart = CGPoint(x: mid.x - 80, y: mid.y)
                var cap = capStart
                if t < 0.45 {
                    cap.x -= 26 * pullPhase
                } else {
                    cap.x = capStart.x - 26 + min(1, release * 2.2) * 66
                }
                if mode == .classic {
                    for dy in [-16.0, 16.0] {
                        ctx.fill(Path(ellipseIn: CGRect(x: mid.x - 30 - 9, y: mid.y + dy - 9, width: 18, height: 18)),
                                 with: .color(Color(red: 0.95, green: 0.55, blue: 0.2)))
                    }
                } else {
                    let ballX = release > 0.42 ? mid.x - 10 + (release - 0.42) * 2.1 * (size.width / 2 - 20) : mid.x - 10
                    ctx.fill(Path(ellipseIn: CGRect(x: min(ballX, size.width - 24) - 6, y: mid.y - 6, width: 12, height: 12)),
                             with: .color(.white))
                }
                if t < 0.45 {
                    var band = Path()
                    band.move(to: cap)
                    band.addLine(to: CGPoint(x: cap.x - 30 * pullPhase, y: cap.y))
                    ctx.stroke(band, with: .color(Color(red: 0.95, green: 0.75, blue: 0.25)), lineWidth: 2 + 4 * pullPhase)
                    ctx.fill(Path(ellipseIn: CGRect(x: cap.x - 30 * pullPhase - 8, y: cap.y - 8, width: 16, height: 16)),
                             with: .color(.white.opacity(0.8)))
                }
                ctx.fill(Path(ellipseIn: CGRect(x: cap.x - 11, y: cap.y - 11, width: 22, height: 22)),
                         with: .color(Color(red: 0.85, green: 0.33, blue: 0.12)))
                ctx.stroke(Path(ellipseIn: CGRect(x: cap.x - 11, y: cap.y - 11, width: 22, height: 22)),
                           with: .color(.white.opacity(0.8)), lineWidth: 2)
            }
        }
        .accessibilityHidden(true)
    }
}
