import SwiftUI

/// Choose team, formation, format, surface and level before a game.
struct SetupView: View {
    @Environment(AppModel.self) private var app
    @Environment(Navigator.self) private var nav
    let mode: GameMode

    private var showsFormat: Bool { mode == .quick || mode == .twoPlayers }
    private var showsLevel: Bool { mode == .quick || mode == .penalties || mode == .classic }
    private var showsFormation: Bool { mode == .quick || mode == .twoPlayers || mode == .training }

    var body: some View {
        @Bindable var model = app
        ZStack {
            ScreenBackground()
            ScrollView {
                VStack(spacing: 22) {
                    if mode != .training {
                        section(mode == .twoPlayers ? app.t(.player1) : app.t(.yourTeam)) {
                            TeamPicker(selection: $model.save.teamID)
                        }
                    }
                    if showsFormation {
                        section(app.t(.formation)) {
                            FormationPicker(selection: $model.save.preferences.formation)
                        }
                    }
                    if mode == .twoPlayers {
                        section(app.t(.player2)) {
                            TeamPicker(selection: $model.save.preferences.player2Team, excluding: app.save.teamID)
                            FormationPicker(selection: $model.save.preferences.player2Formation)
                        }
                    }
                    if showsFormat {
                        section(app.t(.format)) {
                            FormatPicker(format: $model.save.preferences.format)
                        }
                    }
                    if showsFormat {
                        Toggle(isOn: $model.save.preferences.threeTouches) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(app.t(.threeTouches))
                                    .font(.rounded(.headline))
                                    .foregroundStyle(Palette.ink)
                                Text(app.t(.threeTouchesHint))
                                    .font(.rounded(.caption, weight: .medium))
                                    .foregroundStyle(Palette.muted)
                            }
                        }
                        .tint(Palette.accent)
                        .card(padding: 14)
                        .accessibilityIdentifier("threeTouchesToggle")
                    }
                    if showsLevel {
                        section(app.t(.level)) {
                            ChipPicker(options: RivalLevel.allCases, selection: $model.save.preferences.level) { level, _ in
                                HStack(spacing: 6) {
                                    ForEach(0..<level.stars, id: \.self) { _ in
                                        Image(systemName: "star.fill").font(.caption2).foregroundStyle(Palette.amber)
                                    }
                                    Text(Strings.level(level, app.language))
                                        .font(.rounded(.subheadline, weight: .bold))
                                        .foregroundStyle(Palette.ink)
                                }
                            }
                        }
                    }
                    section(app.t(.surface)) {
                        ChipPicker(options: Surface.allCases, selection: $model.save.surface) { surface, _ in
                            Text(Strings.surface(surface, app.language))
                                .font(.rounded(.subheadline, weight: .bold))
                                .foregroundStyle(Palette.ink)
                        }
                    }
                    PrimaryButton(title: app.t(.start), systemImage: "play.fill") {
                        nav.path.append(.match(MatchLaunch.make(mode: mode, app: app)))
                    }
                    .accessibilityIdentifier("setupStart")
                }
                .frame(maxWidth: 640)
                .padding(20)
                .frame(maxWidth: .infinity)
            }
        }
        .screenTitle(Strings.modeName(mode, app.language))
    }

    private func section(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionTitle(text: title)
            content()
        }
    }
}

struct TeamPicker: View {
    @Environment(AppModel.self) private var app
    @Binding var selection: String
    var excluding: String?

    var body: some View {
        ChipPicker(options: Catalog.teams.map(\.id).filter { $0 != excluding }, selection: $selection) { id, _ in
            let team = Catalog.team(id)
            HStack(spacing: 8) {
                CapView(design: team.capDesign, size: 30)
                VStack(alignment: .leading, spacing: 1) {
                    Text(team.name)
                        .font(.rounded(.subheadline, weight: .bold))
                        .foregroundStyle(Palette.ink)
                        .lineLimit(1)
                    HStack(spacing: 3) {
                        Circle().fill(Palette.hex(team.primary)).frame(width: 9, height: 9)
                        Circle().fill(Palette.hex(team.secondary)).frame(width: 9, height: 9)
                            .overlay(Circle().stroke(Palette.cardStroke))
                        Text(team.code).font(.rounded(.caption2, weight: .bold)).foregroundStyle(Palette.muted)
                    }
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel(team.name)
        }
    }
}

struct FormationPicker: View {
    @Binding var selection: Formation

    var body: some View {
        ChipPicker(options: Formation.allCases, selection: $selection) { formation, selected in
            VStack(spacing: 6) {
                FormationThumbnail(formation: formation, color: selected ? Palette.accent : Palette.chalk)
                Text(formation.rawValue)
                    .font(.rounded(.subheadline, weight: .bold))
                    .foregroundStyle(Palette.ink)
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel(formation.rawValue)
        }
    }
}

private struct FormatPicker: View {
    @Environment(AppModel.self) private var app
    @Binding var format: MatchFormat

    private var isTimed: Bool {
        if case .time = format { return true }
        return false
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Picker(app.t(.format), selection: Binding(
                get: { isTimed },
                set: { timed in format = timed ? .time(minutes: 2) : .goals(3) })) {
                Text(app.t(.toGoals)).tag(false)
                Text(app.t(.onTime)).tag(true)
            }
            .pickerStyle(.segmented)
            if case .time(let minutes) = format {
                ChipPicker(options: MatchFormat.minuteOptions, selection: Binding(
                    get: { minutes }, set: { format = .time(minutes: $0) })) { m, _ in
                    Text(app.f(.halves, m)).font(.rounded(.subheadline, weight: .bold)).foregroundStyle(Palette.ink)
                }
            } else if case .goals(let goals) = format {
                ChipPicker(options: MatchFormat.goalOptions, selection: Binding(
                    get: { goals }, set: { format = .goals($0) })) { g, _ in
                    Text(app.f(.firstTo, g)).font(.rounded(.subheadline, weight: .bold)).foregroundStyle(Palette.ink)
                }
            }
        }
    }
}

extension RivalLevel {
    var stars: Int {
        switch self {
        case .substitute: return 1
        case .starter: return 2
        case .star: return 3
        }
    }
}
