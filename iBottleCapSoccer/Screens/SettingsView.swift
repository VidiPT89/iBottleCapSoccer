import SwiftUI

struct SettingsView: View {
    @Environment(AppModel.self) private var app
    @State private var confirmReset = false

    private var version: String {
        let v = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
        let b = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "1"
        return "\(v) (\(b))"
    }

    var body: some View {
        @Bindable var model = app
        Form {
            Section(app.t(.setSectionLook)) {
                Picker(app.t(.setLanguage), selection: $model.save.settings.language) {
                    ForEach(AppLanguage.allCases) { lang in
                        Text(lang.displayName).tag(lang)
                    }
                }
                .accessibilityIdentifier("languagePicker")
                VStack(alignment: .leading, spacing: 8) {
                    Text(app.t(.setAppearance))
                    Picker(app.t(.setAppearance), selection: $model.save.settings.appearance) {
                        Text(app.t(.appearanceSystem)).tag(Appearance.system)
                        Text(app.t(.appearanceLight)).tag(Appearance.light)
                        Text(app.t(.appearanceDark)).tag(Appearance.dark)
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    .accessibilityIdentifier("appearancePicker")
                }
                .padding(.vertical, 4)
            }

            Section(app.t(.setSectionSound)) {
                Toggle(app.t(.setSound), isOn: $model.save.settings.soundOn)
                if app.settings.soundOn {
                    HStack {
                        Image(systemName: "speaker.fill").foregroundStyle(Palette.muted)
                        Slider(value: $model.save.settings.volume, in: 0...1) { editing in
                            if !editing { app.audio.play(.clinkMid) }
                        }
                        .accessibilityLabel(app.t(.setVolume))
                        Image(systemName: "speaker.wave.3.fill").foregroundStyle(Palette.muted)
                    }
                }
                Toggle(app.t(.setHaptics), isOn: $model.save.settings.haptics)
            }

            Section {
                Toggle(app.t(.setAimLine), isOn: $model.save.settings.aimLine)
                VStack(alignment: .leading, spacing: 8) {
                    Text(app.t(.setSensitivity))
                    Picker(app.t(.setSensitivity), selection: $model.save.settings.sensitivity) {
                        Text(app.t(.sensLow)).tag(PullSensitivity.low)
                        Text(app.t(.sensMedium)).tag(PullSensitivity.medium)
                        Text(app.t(.sensHigh)).tag(PullSensitivity.high)
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                }
                .padding(.vertical, 4)
                Toggle(app.t(.setTurnClock), isOn: $model.save.settings.turnClock)
                VStack(alignment: .leading, spacing: 8) {
                    Text(app.t(.setPauseSide))
                    Picker(app.t(.setPauseSide), selection: $model.save.settings.pauseSide) {
                        Text(app.t(.sideLeft)).tag(HandSide.left)
                        Text(app.t(.sideRight)).tag(HandSide.right)
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                }
                .padding(.vertical, 4)
            } header: {
                Text(app.t(.setSectionGame))
            } footer: {
                Text(app.t(.setTurnClockFooter))
            }

            Section(app.t(.setSectionProgress)) {
                Button(role: .destructive) {
                    confirmReset = true
                } label: {
                    Label(app.t(.setReset), systemImage: "trash")
                }
                .confirmationDialog(app.t(.setResetConfirm), isPresented: $confirmReset, titleVisibility: .visible) {
                    Button(app.t(.setResetAction), role: .destructive) { app.resetProgress() }
                    Button(app.t(.cancel), role: .cancel) {}
                }
            }

            Section(app.t(.setAbout)) {
                HStack {
                    Text(app.t(.setVersion))
                    Spacer()
                    Text(version).foregroundStyle(Palette.muted)
                }
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 12) {
                        AppLogo(size: 56)
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(app.t(.appName)).font(.rounded(.headline))
                            Text(Credits.developer)
                                .font(.rounded(.subheadline, weight: .medium))
                                .foregroundStyle(Palette.muted)
                                .accessibilityIdentifier("aboutDeveloper")
                        }
                    }
                    if let site = URL(string: Credits.website) {
                        Link(destination: site) {
                            Label(Credits.website, systemImage: "globe")
                        }
                        .accessibilityHint(app.t(.a11yOpenLink))
                    }
                    if let github = URL(string: Credits.github) {
                        Link(destination: github) {
                            Label(Credits.github, systemImage: "chevron.left.forwardslash.chevron.right")
                        }
                        .accessibilityHint(app.t(.a11yOpenLink))
                    }
                    if let privacy = URL(string: Credits.privacy) {
                        Link(destination: privacy) {
                            Label(app.t(.setPrivacy), systemImage: "hand.raised.fill")
                        }
                        .accessibilityHint(app.t(.a11yOpenLink))
                        .accessibilityIdentifier("privacyLink")
                    }
                }
                .padding(.vertical, 6)
            }
        }
        .scrollContentBackground(.hidden)
        .background(ScreenBackground())
        .navigationTitle(app.t(.settings))
        .navigationBarTitleDisplayMode(.large)
        .tint(Palette.accent)
    }
}
