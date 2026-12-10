import SpriteKit
import SwiftUI

/// Creates the game once and keeps it for the life of the screen.
struct MatchView: View {
    @Environment(AppModel.self) private var app
    let launch: MatchLaunch
    let onExit: () -> Void
    var onNextRound: (() -> Void)?
    @State private var session: (controller: MatchController, scene: MatchScene)?

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            if let session {
                MatchScreen(controller: session.controller, scene: session.scene, onExit: onExit, onNextRound: onNextRound)
            }
        }
        .navigationBarBackButtonHidden(true)
        .toolbar(.hidden, for: .navigationBar)
        .onAppear {
            guard session == nil else { return }
            let controller = MatchController(launch: launch, app: app)
            let scene = MatchScene(controller: controller, sensitivity: app.settings.sensitivity, aimLine: app.settings.aimLine)
            session = (controller, scene)
        }
    }
}

private struct MatchScreen: View {
    @Environment(AppModel.self) private var app
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    let controller: MatchController
    let scene: MatchScene
    let onExit: () -> Void
    let onNextRound: (() -> Void)?
    @State private var unlockShown: String?

    private var isTwoPlayers: Bool { controller.launch.mode == .twoPlayers }

    var body: some View {
        GeometryReader { geo in
            let landscape = geo.size.width > geo.size.height * 1.05
            ZStack {
                SpriteView(scene: scene, preferredFramesPerSecond: 120, options: [.ignoresSiblingOrder])
                    .ignoresSafeArea()
                    .accessibilityLabel(app.t(.a11yPitch))
                    .accessibilityValue("\(app.t(.flicksStat)) \(controller.hud.flicks)")
                    .accessibilityIdentifier("pitch")

                PitchAccessibilityOverlay(controller: controller)

                if landscape {
                    HStack(alignment: .top) {
                        VStack(spacing: 14) {
                            if isTwoPlayers {
                                TurnBar(controller: controller, side: .away, showsScore: true, showsPause: false, vertical: true)
                            } else {
                                ScoreboardBar(controller: controller, vertical: true)
                            }
                            Spacer()
                        }
                        .frame(width: 230)
                        Spacer()
                        VStack {
                            Spacer()
                            TurnBar(controller: controller, side: .home, showsScore: isTwoPlayers, showsPause: true,
                                    vertical: true, onPause: controller.pause)
                        }
                        .frame(width: 230)
                    }
                    .padding(20)
                } else {
                    VStack(spacing: 0) {
                        if isTwoPlayers {
                            TurnBar(controller: controller, side: .away, showsScore: true, showsPause: false)
                                .rotationEffect(.degrees(180))
                        } else {
                            ScoreboardBar(controller: controller)
                        }
                        Spacer()
                        TurnBar(controller: controller, side: .home, showsScore: isTwoPlayers, showsPause: true,
                                onPause: controller.pause)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 6)
                }

                if let banner = controller.banner {
                    BannerView(banner: banner)
                        .id(banner.id)
                        .transition(reduceMotion ? .opacity : .scale(scale: 0.6).combined(with: .opacity))
                        .allowsHitTesting(false)
                }

                if controller.isReplaying {
                    ReplayBadge(title: app.t(.replay)) { controller.stopReplay() }
                }

                if controller.isPaused {
                    PauseMenu(onResume: controller.resume, onRestart: controller.restart, onLeave: onExit)
                        .transition(.opacity)
                }

                if let summary = controller.summary {
                    SummaryView(controller: controller, summary: summary,
                                onAgain: controller.restart,
                                onNext: summary.showsNextRound ? onNextRound : nil,
                                onExit: onExit)
                        .transition(reduceMotion ? .opacity : .move(edge: .bottom).combined(with: .opacity))
                }

                if let id = unlockShown, let cap = Catalog.cap(id) {
                    UnlockView(design: cap) {
                        app.pendingUnlocks.removeAll { $0 == id }
                        unlockShown = nil
                        showNextUnlock()
                    }
                    .transition(.opacity)
                    .zIndex(10)
                }
            }
            .animation(.spring(response: 0.4, dampingFraction: 0.75), value: controller.banner)
            .animation(.easeInOut(duration: 0.25), value: controller.isPaused)
            .animation(.spring(response: 0.5, dampingFraction: 0.85), value: controller.summary)
            .onAppear { configureScene(geo: geo, landscape: landscape) }
            .onChange(of: geo.size) { _, _ in configureScene(geo: geo, landscape: geo.size.width > geo.size.height * 1.05) }
        }
        .persistentSystemOverlays(.hidden)
        .onChange(of: colorScheme) { _, scheme in scene.darkMode = scheme == .dark }
        .onChange(of: scenePhase) { _, phase in
            if phase != .active { controller.pause() }
        }
        .onChange(of: controller.summary) { _, summary in
            if summary != nil {
                Task {
                    try? await Task.sleep(for: .seconds(0.9))
                    showNextUnlock()
                }
            }
        }
    }

    private func configureScene(geo: GeometryProxy, landscape: Bool) {
        scene.darkMode = colorScheme == .dark
        scene.reduceMotion = reduceMotion
        let safe = geo.safeAreaInsets
        if landscape {
            scene.insets = UIEdgeInsets(top: safe.top + 12, left: 260, bottom: safe.bottom + 12, right: 260)
        } else {
            scene.insets = UIEdgeInsets(top: safe.top + 92, left: 8, bottom: safe.bottom + 92, right: 8)
        }
    }

    private func showNextUnlock() {
        guard unlockShown == nil, controller.summary != nil, let next = app.pendingUnlocks.first else { return }
        app.audio.play(.psst)
        withAnimation { unlockShown = next }
    }
}

// MARK: - HUD pieces

private struct ScoreboardBar: View {
    @Environment(AppModel.self) private var app
    let controller: MatchController
    var vertical = false

    var body: some View {
        let hud = controller.hud
        let layout = vertical ? AnyLayout(VStackLayout(spacing: 12)) : AnyLayout(HStackLayout(spacing: 10))
        layout {
            teamBlock(.home, score: hud.homeScore)
            centre(hud)
            teamBlock(.away, score: hud.awayScore)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .environment(\.colorScheme, .dark)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(app.f(.a11yScore, controller.name(for: .home), hud.homeScore,
                                  controller.name(for: .away), hud.awayScore))
        .accessibilityIdentifier("scoreboard")
    }

    @ViewBuilder
    private func teamBlock(_ side: Side, score: Int) -> some View {
        let showsScore = !controller.launch.mode.isSolo
        HStack(spacing: 8) {
            if side == .away && !vertical, showsScore { FlipScore(value: score) }
            VStack(spacing: 2) {
                CapView(design: controller.design(for: side), size: 30)
                Text(side == .home ? controller.homeTeam.code : controller.awayTeam.code)
                    .font(.rounded(.caption2, weight: .bold))
                    .foregroundStyle(.white.opacity(0.8))
            }
            if side == .home || vertical, showsScore { FlipScore(value: score) }
        }
        .opacity(side == .away && controller.launch.mode.isSolo ? 0 : 1)
    }

    @ViewBuilder
    private func centre(_ hud: HUDState) -> some View {
        VStack(spacing: 4) {
            if let clock = hud.clockText {
                Text(clock)
                    .font(.system(.title3, design: .monospaced, weight: .bold))
                    .foregroundStyle(.white)
                if let half = hud.halfLabel {
                    Text(half).font(.rounded(.caption2, weight: .semibold)).foregroundStyle(.white.opacity(0.7))
                }
            } else if hud.goldenGoal {
                Label(app.t(.goldenGoal), systemImage: "star.circle.fill")
                    .font(.rounded(.caption, weight: .bold))
                    .foregroundStyle(Color(red: 1, green: 0.8, blue: 0.3))
            } else if let flicks = hud.flicksLeft {
                Text(app.f(.flicksLeft, flicks))
                    .font(.rounded(.headline))
                    .foregroundStyle(.white)
                    .accessibilityIdentifier("flicksLeft")
            } else if let goals = hud.trainingGoals {
                Text(app.f(.trainingGoals, goals))
                    .font(.rounded(.headline))
                    .foregroundStyle(.white)
            } else {
                Text(Strings.modeName(controller.launch.mode, app.language))
                    .font(.rounded(.caption, weight: .bold))
                    .foregroundStyle(.white.opacity(0.8))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            if let kicks = hud.kicks {
                KickDots(kicks: kicks)
            }
        }
        .frame(maxWidth: .infinity)
    }
}

private struct FlipScore: View {
    let value: Int

    var body: some View {
        HStack(spacing: 2) {
            if value >= 10 { FlipDigit(value: value / 10 % 10, size: 38) }
            FlipDigit(value: value % 10, size: 38)
        }
    }
}

private struct KickDots: View {
    let kicks: [[Bool]]

    var body: some View {
        VStack(spacing: 3) {
            ForEach(0..<2, id: \.self) { side in
                HStack(spacing: 3) {
                    ForEach(0..<max(5, kicks[side].count), id: \.self) { i in
                        Circle()
                            .fill(i < kicks[side].count ? (kicks[side][i] ? Color.green : Color.red) : Color.white.opacity(0.25))
                            .frame(width: 8, height: 8)
                    }
                }
            }
        }
        .accessibilityHidden(true)
    }
}

private struct TurnBar: View {
    @Environment(AppModel.self) private var app
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let controller: MatchController
    let side: Side
    let showsScore: Bool
    let showsPause: Bool
    var vertical = false
    var onPause: () -> Void = {}

    private var isMyTurn: Bool { controller.hud.activeSide == side }

    var body: some View {
        let pauseLeft = app.settings.pauseSide == .left
        let layout = vertical ? AnyLayout(VStackLayout(spacing: 12)) : AnyLayout(HStackLayout(spacing: 10))
        layout {
            if showsPause && pauseLeft && !vertical { pauseButton }
            if showsScore {
                HStack(spacing: 8) {
                    CapView(design: controller.design(for: side), size: 30)
                    FlipScore(value: side == .home ? controller.hud.homeScore : controller.hud.awayScore)
                }
            }
            status
            actionButton
            if showsPause && (!pauseLeft || vertical) { pauseButton }
        }
        .padding(10)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .environment(\.colorScheme, .dark)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(side == .home ? "turnBar" : "turnBarTop")
    }

    private var pauseButton: some View {
        Button {
            app.tap()
            onPause()
        } label: {
            Image(systemName: "pause.fill")
                .font(.rounded(.headline))
                .foregroundStyle(.white)
                .frame(width: 44, height: 44)
                .background(Circle().fill(.white.opacity(0.14)))
        }
        .buttonStyle(SpringPress())
        .accessibilityLabel(app.t(.pause))
        .accessibilityIdentifier("pauseButton")
    }

    private var statusText: String {
        let hud = controller.hud
        guard let active = hud.activeSide else { return " " }
        if hud.placingKeeper {
            return controller.launch.isHuman(active) ? app.t(.placeKeeper) : app.t(.rivalPlacing)
        }
        if controller.launch.mode == .twoPlayers {
            return active == side ? app.t(.yourTurn) : app.f(.turnOf, controller.name(for: active))
        }
        if controller.launch.isHuman(active) { return app.t(.yourTurn) }
        return controller.rivalThinking ? app.t(.rivalThinking) : app.t(.rivalTurn)
    }

    private var status: some View {
        HStack(spacing: 8) {
            ZStack {
                Circle().stroke(.white.opacity(0.18), lineWidth: 4)
                if let f = controller.hud.turnFraction, isMyTurn || controller.launch.mode != .twoPlayers {
                    Circle()
                        .trim(from: 0, to: f)
                        .stroke(f > 0.3 ? Palette.accent : Color.red, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .animation(.linear(duration: 0.2), value: f)
                }
                Circle()
                    .fill(isMyTurn ? Palette.accent : .white.opacity(0.3))
                    .frame(width: 10, height: 10)
                    .scaleEffect(isMyTurn && !reduceMotion ? 1.15 : 1)
            }
            .frame(width: 30, height: 30)
            VStack(alignment: .leading, spacing: 3) {
                Text(statusText)
                    .font(.rounded(.subheadline, weight: .bold))
                    .foregroundStyle(.white)
                    .lineLimit(2)
                    .minimumScaleFactor(0.75)
                    .accessibilityIdentifier("turnStatus")
                if let left = controller.hud.touchesLeft, isMyTurn || controller.launch.mode != .twoPlayers {
                    let touch = MatchEngine.maxTouches - left + 1
                    HStack(spacing: 4) {
                        ForEach(1...MatchEngine.maxTouches, id: \.self) { i in
                            Capsule()
                                .fill(i <= touch ? Palette.amber : .white.opacity(0.22))
                                .frame(width: 14, height: 5)
                        }
                    }
                    .animation(.spring(response: 0.3), value: touch)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(app.f(.touchShort, touch))
                    .accessibilityIdentifier("touches")
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private var actionButton: some View {
        if controller.hud.placingKeeper && controller.canPlaceKeeper && isMyTurn {
            Button(app.t(.ready)) { controller.confirmKeeper() }
                .font(.rounded(.subheadline))
                .foregroundStyle(Palette.onAccent)
                .padding(.horizontal, 14)
                .frame(minHeight: 44)
                .background(Capsule().fill(Palette.accent))
                .buttonStyle(SpringPress())
                .accessibilityIdentifier("readyButton")
        } else if controller.launch.mode == .training && side == .home {
            Button {
                controller.resetTraining()
            } label: {
                Label(app.t(.resetPieces), systemImage: "arrow.counterclockwise")
                    .font(.rounded(.subheadline))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12)
                    .frame(minHeight: 44)
                    .background(Capsule().fill(.white.opacity(0.16)))
            }
            .buttonStyle(SpringPress())
        } else if controller.replayAvailable && side == .home {
            Button {
                controller.startReplay()
            } label: {
                Image(systemName: "gobackward")
                    .font(.rounded(.headline))
                    .foregroundStyle(.white)
                    .frame(width: 44, height: 44)
                    .background(Circle().fill(.white.opacity(0.14)))
            }
            .buttonStyle(SpringPress())
            .accessibilityLabel(app.t(.replay))
            .transition(.scale.combined(with: .opacity))
        }
    }
}

private struct BannerView: View {
    let banner: Banner

    private var color: Color {
        switch banner.style {
        case .goal: return Palette.accent
        case .info: return Color(red: 0.25, green: 0.5, blue: 0.95)
        case .warning: return Color(red: 0.85, green: 0.3, blue: 0.25)
        case .success: return Palette.grass
        }
    }

    var body: some View {
        VStack(spacing: 4) {
            Text(banner.title)
                .font(.system(size: banner.style == .goal ? 64 : 30, weight: .black, design: .rounded))
                .foregroundStyle(.white)
                .shadow(color: color.opacity(0.9), radius: 0, x: 3, y: 3)
                .shadow(color: .black.opacity(0.4), radius: 10, y: 6)
                .multilineTextAlignment(.center)
            if let subtitle = banner.subtitle {
                Text(subtitle)
                    .font(.rounded(.headline, weight: .bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(color))
            }
        }
        .padding(24)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.updatesFrequently)
    }
}

private struct ReplayBadge: View {
    let title: String
    let onStop: () -> Void

    var body: some View {
        VStack {
            Button(action: onStop) {
                Label(title, systemImage: "record.circle")
                    .font(.rounded(.headline))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(Capsule().fill(Color.red.opacity(0.85)))
            }
            .padding(.top, 110)
            Spacer()
        }
    }
}

private struct PauseMenu: View {
    @Environment(AppModel.self) private var app
    let onResume: () -> Void
    let onRestart: () -> Void
    let onLeave: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.55).ignoresSafeArea()
                .onTapGesture(perform: onResume)
            VStack(spacing: 14) {
                Text(app.t(.pause))
                    .font(.rounded(.largeTitle))
                    .foregroundStyle(Palette.ink)
                PrimaryButton(title: app.t(.resume), systemImage: "play.fill", action: onResume)
                    .accessibilityIdentifier("resumeButton")
                menuButton(app.t(.restart), "arrow.counterclockwise", onRestart)
                menuButton(app.t(.leaveMatch), "rectangle.portrait.and.arrow.right", onLeave)
                    .accessibilityIdentifier("leaveButton")
            }
            .frame(maxWidth: 360)
            .card(padding: 22)
            .padding(30)
        }
    }

    private func menuButton(_ title: String, _ icon: String, _ action: @escaping () -> Void) -> some View {
        Button {
            app.tap()
            action()
        } label: {
            Label(title, systemImage: icon)
                .font(.rounded(.headline))
                .foregroundStyle(Palette.ink)
                .frame(maxWidth: .infinity, minHeight: 52)
                .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Palette.background))
        }
        .buttonStyle(SpringPress())
    }
}

// MARK: - Accessibility

/// VoiceOver gets one element per playable cap, with actions to aim and set power without dragging.
private struct PitchAccessibilityOverlay: View {
    @Environment(AppModel.self) private var app
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    let controller: MatchController

    var body: some View {
        if voiceOver, let layout = controller.layout, controller.hud.activeSide != nil, controller.isHumanTurn, !controller.hud.placingKeeper {
            GeometryReader { geo in
                let caps = controller.world.discs.filter { $0.kind == .cap && controller.canPlayerFlick($0.id) }
                // The ball and the rival caps are read out too, so the aim has something to go by.
                let others = controller.world.discs.filter { d in
                    d.kind == .ball || (d.side != nil && d.side != controller.activeSide)
                }
                ForEach(others, id: \.id) { d in
                    let p = layout.point(d.pos)
                    Color.clear
                        .frame(width: 30, height: 30)
                        .position(x: p.x, y: geo.size.height - p.y)
                        .accessibilityElement()
                        .accessibilityLabel(d.kind == .ball ? app.t(.a11yBall) : app.f(.a11yRivalCap, Lineup.capIndex(d.id) + 1))
                        .accessibilityAddTraits(.isStaticText)
                        .accessibilityHidden(controller.launch.mode == .twoPlayers && d.kind != .ball)
                }
                ForEach(caps, id: \.id) { cap in
                    let p = layout.point(cap.pos)
                    let aim = controller.aim(for: cap.id)
                    let degrees = Int((aim.angle * 180 / .pi).truncatingRemainder(dividingBy: 360))
                    Color.clear
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                        .position(x: p.x, y: geo.size.height - p.y)
                        .accessibilityElement()
                        .accessibilityLabel(app.f(.a11yYourCap, Lineup.capIndex(cap.id) + 1)
                                            + (cap.isKeeper ? ", " + app.t(.a11yKeeper) : ""))
                        .accessibilityValue(app.f(.a11yAimValue, degrees, Int(aim.power * 100)))
                        .accessibilityAction(named: app.t(.a11yFlick)) { controller.accessibleFlick(cap.id) }
                        .accessibilityAction(named: app.t(.a11yAimLeft)) { controller.adjustAim(cap.id, angle: 0.17) }
                        .accessibilityAction(named: app.t(.a11yAimRight)) { controller.adjustAim(cap.id, angle: -0.17) }
                        .accessibilityAction(named: app.t(.a11yMorePower)) { controller.adjustAim(cap.id, power: 0.1) }
                        .accessibilityAction(named: app.t(.a11yLessPower)) { controller.adjustAim(cap.id, power: -0.1) }
                        .accessibilityAction { controller.accessibleFlick(cap.id) }
                }
            }
            .ignoresSafeArea()
        } else if voiceOver, controller.hud.placingKeeper, controller.canPlaceKeeper, let p = controller.penalty {
            Color.clear
                .frame(width: 60, height: 60)
                .accessibilityElement()
                .accessibilityLabel(app.t(.placeKeeper))
                .accessibilityAction(named: app.t(.a11yKeeperLeft)) { controller.placeKeeper(x: p.keeperX - 1.5) }
                .accessibilityAction(named: app.t(.a11yKeeperRight)) { controller.placeKeeper(x: p.keeperX + 1.5) }
                .accessibilityAction(named: app.t(.ready)) { controller.confirmKeeper() }
        }
    }
}
