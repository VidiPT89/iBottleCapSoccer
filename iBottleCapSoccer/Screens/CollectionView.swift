import CoreMotion
import SwiftUI

struct CollectionView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var tab = 0
    @State private var selected: CapDesign?
    @State private var visible = false

    var body: some View {
        ZStack {
            ScreenBackground()
            ScrollView {
                VStack(spacing: 20) {
                    Picker("", selection: $tab) {
                        Text(app.t(.caps)).tag(0)
                        Text(app.t(.teams)).tag(1)
                    }
                    .pickerStyle(.segmented)
                    .accessibilityIdentifier("collectionTabs")

                    if tab == 0 {
                        progressHeader
                        ForEach(CapRarity.allCases, id: \.self) { rarity in
                            capSection(rarity)
                        }
                    } else {
                        teamsGrid
                    }
                }
                .frame(maxWidth: 720)
                .padding(20)
                .frame(maxWidth: .infinity)
            }
        }
        .screenTitle(app.t(.collection))
        .sheet(item: $selected) { cap in
            CapDetailView(design: cap)
                .environment(app)
                .preferredColorScheme(app.settings.appearance.colorScheme)
                .presentationDetents([.large])
        }
        .onAppear { visible = true }
    }

    private var progressHeader: some View {
        let count = app.save.unlockedCaps.count
        return VStack(alignment: .leading, spacing: 8) {
            Text(app.f(.capsCount, count, Catalog.caps.count))
                .font(.rounded(.headline))
                .foregroundStyle(Palette.ink)
            ProgressView(value: Double(count), total: Double(Catalog.caps.count))
                .tint(Palette.accent)
        }
        .card()
    }

    private func capSection(_ rarity: CapRarity) -> some View {
        let caps = Catalog.caps.filter { $0.rarity == rarity }
        let columns = [GridItem(.adaptive(minimum: 92), spacing: 14)]
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                SectionTitle(text: Strings.rarity(rarity, app.language))
                Text("\(caps.filter { app.save.unlockedCaps.contains($0.id) }.count)/\(caps.count)")
                    .font(.rounded(.subheadline, weight: .bold))
                    .foregroundStyle(Palette.muted)
            }
            LazyVGrid(columns: columns, spacing: 14) {
                ForEach(Array(caps.enumerated()), id: \.element.id) { i, cap in
                    let unlocked = app.save.unlockedCaps.contains(cap.id)
                    Button {
                        app.tap()
                        selected = cap
                    } label: {
                        VStack(spacing: 6) {
                            ZStack(alignment: .topTrailing) {
                                CapView(design: cap, size: 66, locked: !unlocked)
                                if !unlocked {
                                    Image(systemName: "lock.fill")
                                        .font(.caption)
                                        .foregroundStyle(Palette.muted)
                                        .padding(5)
                                        .background(Circle().fill(Palette.card))
                                } else if app.save.capID == cap.id {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(Palette.accent)
                                        .background(Circle().fill(Palette.card))
                                }
                            }
                            Text(unlocked ? Strings.capName(cap.id, app.language) : app.t(.locked))
                                .font(.rounded(.caption, weight: .semibold))
                                .foregroundStyle(unlocked ? Palette.ink : Palette.muted)
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Palette.card))
                    }
                    .buttonStyle(SpringPress())
                    .accessibilityLabel(unlocked ? Strings.capName(cap.id, app.language)
                                        : app.t(.locked) + ", " + Strings.condition(cap.condition, app.language))
                    .accessibilityIdentifier("cap.\(cap.id)")
                    .staggeredEntrance(i, visible: visible, reduceMotion: reduceMotion)
                }
            }
        }
    }

    private var teamsGrid: some View {
        @Bindable var model = app
        return LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 14)], spacing: 14) {
            ForEach(Catalog.teams) { team in
                let chosen = app.save.teamID == team.id
                Button {
                    app.tap()
                    model.save.teamID = team.id
                } label: {
                    VStack(spacing: 10) {
                        CapView(design: team.capDesign, size: 64)
                        Text(team.name)
                            .font(.rounded(.subheadline, weight: .bold))
                            .foregroundStyle(Palette.ink)
                            .multilineTextAlignment(.center)
                            .lineLimit(2)
                            .minimumScaleFactor(0.8)
                        HStack(spacing: 4) {
                            Capsule().fill(Palette.hex(team.primary)).frame(width: 22, height: 8)
                            Capsule().fill(Palette.hex(team.secondary)).frame(width: 22, height: 8)
                                .overlay(Capsule().stroke(Palette.cardStroke))
                        }
                    }
                    .frame(maxWidth: .infinity, minHeight: 150)
                    .card(padding: 12)
                    .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .strokeBorder(chosen ? Palette.accent : .clear, lineWidth: 2.5))
                }
                .buttonStyle(SpringPress())
                .accessibilityLabel(team.name)
                .accessibilityAddTraits(chosen ? .isSelected : [])
            }
        }
    }
}

/// A cap up close: spin it with a finger; the shine follows the tilt of the device.
struct CapDetailView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let design: CapDesign
    @State private var angle: Double = 0
    @State private var dragStart: Double?
    @State private var tilt = TiltReader()

    private var unlocked: Bool { app.save.unlockedCaps.contains(design.id) }

    var body: some View {
        @Bindable var model = app
        VStack(spacing: 24) {
            HStack {
                Spacer()
                Button(app.t(.close)) { dismiss() }
                    .font(.rounded(.headline))
            }
            Spacer()
            ZStack {
                Circle()
                    .fill(RadialGradient(colors: [(design.isGolden ? Color.yellow : Palette.accent).opacity(0.3), .clear],
                                         center: .center, startRadius: 20, endRadius: 190))
                    .frame(width: 360, height: 360)
                Image(uiImage: CapImages.cap(design, size: 440, light: tilt.light))
                    .resizable()
                    .frame(width: 220, height: 220)
                    .saturation(unlocked ? 1 : 0)
                    .opacity(unlocked ? 1 : 0.45)
                    .rotationEffect(.degrees(angle))
                    .shadow(color: .black.opacity(0.35), radius: 18, x: 8, y: 16)
                    .gesture(
                        DragGesture()
                            .onChanged { value in
                                if dragStart == nil { dragStart = angle }
                                angle = (dragStart ?? 0) + Double(value.translation.width) * 0.8
                            }
                            .onEnded { value in
                                dragStart = nil
                                let fling = Double(value.predictedEndTranslation.width - value.translation.width) * 0.5
                                withAnimation(.interpolatingSpring(stiffness: 30, damping: 8)) { angle += fling }
                            }
                    )
                    .accessibilityLabel(Strings.capName(design.id, app.language))
                    .accessibilityHint(app.t(.spinHint))
            }
            VStack(spacing: 8) {
                Text(Strings.capName(design.id, app.language))
                    .font(.rounded(.largeTitle))
                    .foregroundStyle(Palette.ink)
                Tag(text: Strings.rarity(design.rarity, app.language), color: design.isGolden ? Palette.amber : Palette.accent)
                Text(unlocked ? app.t(.spinHint) : Strings.condition(design.condition, app.language))
                    .font(.rounded(.subheadline, weight: .medium))
                    .foregroundStyle(Palette.muted)
                    .multilineTextAlignment(.center)
            }
            Spacer()
            if unlocked {
                if app.save.capID == design.id {
                    Label(app.t(.inUse), systemImage: "checkmark.circle.fill")
                        .font(.rounded(.headline))
                        .foregroundStyle(Palette.accent)
                        .frame(minHeight: 64)
                } else {
                    PrimaryButton(title: app.t(.useForTeam), systemImage: "checkmark.circle") {
                        model.save.capID = design.id
                    }
                    .accessibilityIdentifier("useCap")
                }
            }
        }
        .padding(24)
        .background(ScreenBackground())
        .onAppear { if !reduceMotion { tilt.start() } }
        .onDisappear { tilt.stop() }
    }
}

/// Reads the device tilt to move the cap's highlight.
@Observable
@MainActor
final class TiltReader {
    private(set) var light = CGPoint(x: -0.35, y: 0.4)
    @ObservationIgnored private let motion = CMMotionManager()

    func start() {
        guard motion.isDeviceMotionAvailable else { return }
        motion.deviceMotionUpdateInterval = 1.0 / 30
        motion.startDeviceMotionUpdates(to: .main) { [weak self] data, _ in
            guard let g = data?.gravity else { return }
            let x = (CGFloat(g.x) * 0.8).clamped(-0.7, 0.7)
            let y = (CGFloat(-g.y) * 0.8 - 0.2).clamped(-0.7, 0.7)
            // Quantise so the cached images are reused.
            let q = CGPoint(x: (x * 10).rounded() / 10, y: (y * 10).rounded() / 10)
            MainActor.assumeIsolated {
                if self?.light != q { self?.light = q }
            }
        }
    }

    func stop() {
        motion.stopDeviceMotionUpdates()
    }
}

extension CGFloat {
    func clamped(_ lo: CGFloat, _ hi: CGFloat) -> CGFloat { Swift.min(Swift.max(self, lo), hi) }
}
