import SwiftUI

struct HomeView: View {
    @Environment(AppModel.self) private var app
    @Environment(Navigator.self) private var nav
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.horizontalSizeClass) private var sizeClass
    @State private var visible = false

    var body: some View {
        ZStack(alignment: .top) {
            ScreenBackground()
            LiveBackground()
                .frame(height: 330)
                .mask(LinearGradient(colors: [.black, .black.opacity(0.6), .clear], startPoint: .top, endPoint: .bottom))
                .ignoresSafeArea(edges: .top)
                .accessibilityHidden(true)
            ScrollView {
                VStack(spacing: 18) {
                    header
                        .staggeredEntrance(0, visible: visible, reduceMotion: reduceMotion)
                    if let resume = MatchLaunch.resume(app: app) {
                        ContinueCard(launch: resume) {
                            nav.path.append(.match(resume))
                        }
                        .transition(.scale(scale: 0.9).combined(with: .opacity))
                    }
                    PrimaryButton(title: app.t(.play), subtitle: app.t(.playHint), systemImage: "play.fill") {
                        let launch = MatchLaunch.make(mode: .quick, app: app)
                        nav.go(.match(launch), rulesFor: .quick, app: app)
                    }
                    .accessibilityIdentifier("playButton")
                    .staggeredEntrance(1, visible: visible, reduceMotion: reduceMotion)

                    LazyVGrid(columns: columns, spacing: 14) {
                        ForEach(Array(cards.enumerated()), id: \.offset) { i, card in
                            HomeCard(card: card)
                                .staggeredEntrance(i + 2, visible: visible, reduceMotion: reduceMotion)
                        }
                    }

                    SurfacePicker()
                        .staggeredEntrance(11, visible: visible, reduceMotion: reduceMotion)
                }
                .frame(maxWidth: 720)
                .padding(.horizontal, 20)
                .padding(.top, 150)
                .padding(.bottom, 30)
                .frame(maxWidth: .infinity)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .onAppear { visible = true }
    }

    private var columns: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: 14), count: sizeClass == .regular ? 4 : 2)
    }

    private var header: some View {
        HStack(spacing: 14) {
            AppLogo(size: 64)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(app.t(.appName))
                    .font(.rounded(.largeTitle))
                    .foregroundStyle(Palette.ink)
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)
                Text(app.t(.tagline))
                    .font(.rounded(.subheadline, weight: .semibold))
                    .foregroundStyle(Palette.muted)
            }
            Spacer(minLength: 0)
        }
        .padding(14)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    private var cards: [HomeCard.Model] {
        let save = app.save
        let streak = save.daily.currentStreak(today: app.today)
        let dailyLine = save.daily.isDone(on: app.today) ? app.t(.dailyDoneToday) : app.t(.dailyNew)
        let streakLine = streak == 1 ? app.t(.dayStreakOne) : app.f(.dayStreak, streak)
        let cupLine: String
        if let cup = save.cup, !cup.isOver, let opp = cup.opponent {
            cupLine = app.f(.cupRoundNext, Catalog.team(opp).name)
        } else {
            cupLine = app.t(.cupStart)
        }
        let leagueLine: String
        if let league = save.league, !league.isOver {
            leagueLine = app.f(.leagueCardRound, league.round + 1, league.playerPosition)
        } else {
            leagueLine = app.t(.leagueStart)
        }
        return [
            .init(id: "modes", title: app.t(.modes), detail: app.t(.modesDetail), icon: "square.grid.2x2.fill", tint: Palette.accent) {
                nav.path.append(.modes)
            },
            .init(id: "cup", title: app.t(.cup), detail: cupLine, icon: "trophy.fill", tint: Palette.amber) {
                nav.path.append(.cup)
            },
            .init(id: "league", title: app.t(.modeLeague), detail: leagueLine, icon: GameMode.league.icon,
                  tint: GameMode.league.tint) {
                nav.path.append(.league)
            },
            .init(id: "daily", title: app.t(.daily), detail: streak > 0 ? "\(streakLine) · \(dailyLine)" : dailyLine, icon: "calendar", tint: Palette.grass,
                  badge: streak > 0 ? "\(streak)" : nil) {
                let launch = MatchLaunch.make(mode: .daily, app: app)
                nav.go(.match(launch), rulesFor: .daily, app: app)
            },
            .init(id: "puzzles", title: app.t(.modePuzzles),
                  detail: app.f(.puzzleStarsTotal, save.totalPuzzleStars, Puzzles.count * 3), icon: GameMode.puzzles.icon,
                  tint: GameMode.puzzles.tint) {
                nav.path.append(.puzzles)
            },
            .init(id: "collection", title: app.t(.collection),
                  detail: app.f(.capsCount, save.unlockedCaps.count, Catalog.caps.count), icon: "circle.hexagongrid.fill",
                  tint: Color(red: 0.55, green: 0.4, blue: 0.85)) {
                nav.path.append(.collection)
            },
            .init(id: "records", title: app.t(.records), detail: app.f(.winsCount, save.records.wins), icon: "chart.bar.fill",
                  tint: Color(red: 0.2, green: 0.55, blue: 0.85)) {
                nav.path.append(.records)
            },
            .init(id: "settings", title: app.t(.settings), detail: app.language.displayName, icon: "gearshape.fill",
                  tint: Palette.muted) {
                nav.path.append(.settings)
            },
        ]
    }
}

/// A match left half way: the teams, the score and a button to carry on, or to throw it away.
private struct ContinueCard: View {
    @Environment(AppModel.self) private var app
    let launch: MatchLaunch
    let onContinue: () -> Void
    @State private var confirmDiscard = false

    var body: some View {
        let snapshot = launch.resumed
        let home = Catalog.team(launch.homeTeam), away = Catalog.team(launch.awayTeam)
        HStack(spacing: 12) {
            Button {
                app.tap()
                onContinue()
            } label: {
                HStack(spacing: 12) {
                    HStack(spacing: -10) {
                        CapView(design: app.playerCap, size: 40)
                        CapView(design: away.capDesign, size: 40)
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text(app.t(.continueMatch))
                            .font(.rounded(.headline))
                            .foregroundStyle(Palette.ink)
                        Text("\(home.code) \(snapshot?.score.first ?? 0) – \(snapshot?.score.last ?? 0) \(away.code) · \(Strings.modeName(launch.mode, app.language))")
                            .font(.rounded(.caption, weight: .semibold))
                            .foregroundStyle(Palette.muted)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                    Spacer(minLength: 0)
                    Image(systemName: "play.circle.fill")
                        .font(.system(size: 30))
                        .foregroundStyle(Palette.accent)
                }
            }
            .buttonStyle(SpringPress())
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("continueMatch")
            Button {
                app.tap()
                confirmDiscard = true
            } label: {
                Image(systemName: "xmark")
                    .font(.rounded(.subheadline))
                    .foregroundStyle(Palette.muted)
                    .frame(width: 44, height: 44)
            }
            .accessibilityLabel(app.t(.a11yDiscardMatch))
            .accessibilityIdentifier("discardMatch")
        }
        .card(padding: 12)
        .confirmationDialog(app.t(.a11yDiscardMatch), isPresented: $confirmDiscard, titleVisibility: .visible) {
            Button(app.t(.discardMatch), role: .destructive) {
                withAnimation(.spring(response: 0.35)) { app.save.resume = nil }
            }
            .accessibilityIdentifier("confirmDiscard")
            Button(app.t(.cancel), role: .cancel) {}
        }
    }
}

private struct HomeCard: View {
    struct Model {
        var id: String
        var title: String
        var detail: String
        var icon: String
        var tint: Color
        var badge: String?
        var action: () -> Void
    }

    @Environment(AppModel.self) private var app
    let card: Model

    var body: some View {
        Button {
            app.tap()
            card.action()
        } label: {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Image(systemName: card.icon)
                        .font(.rounded(.title3))
                        .foregroundStyle(card.tint)
                        .frame(width: 42, height: 42)
                        .background(Circle().fill(card.tint.opacity(0.15)))
                    Spacer()
                    if let badge = card.badge {
                        Label(badge, systemImage: "flame.fill")
                            .font(.rounded(.caption, weight: .bold))
                            .foregroundStyle(Palette.onAccent)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(Palette.accent))
                    }
                }
                Text(card.title)
                    .font(.rounded(.headline))
                    .foregroundStyle(Palette.ink)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
                Text(card.detail)
                    .font(.rounded(.caption, weight: .medium))
                    .foregroundStyle(Palette.muted)
                    .lineLimit(2)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(maxWidth: .infinity, minHeight: 120, alignment: .topLeading)
            .card(padding: 14)
        }
        .buttonStyle(SpringPress())
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("card.\(card.id)")
    }
}

/// Choose the floor for the next games, with a small preview of each.
private struct SurfacePicker: View {
    @Environment(AppModel.self) private var app
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        @Bindable var model = app
        VStack(alignment: .leading, spacing: 8) {
            SectionTitle(text: app.t(.surface))
            ChipPicker(options: Surface.allCases, selection: $model.save.surface) { surface, _ in
                HStack(spacing: 10) {
                    SurfacePreview(surface: surface, dark: scheme == .dark)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(Strings.surface(surface, app.language))
                            .font(.rounded(.subheadline, weight: .bold))
                            .foregroundStyle(Palette.ink)
                        Text(Strings.surfaceDetail(surface, app.language))
                            .font(.rounded(.caption2, weight: .medium))
                            .foregroundStyle(Palette.muted)
                            .lineLimit(2)
                            .frame(width: 130, alignment: .leading)
                    }
                }
            }
        }
    }
}

struct SurfacePreview: View {
    let surface: Surface
    let dark: Bool

    var body: some View {
        Image(uiImage: SurfacePreviewCache.image(surface, dark: dark))
            .resizable()
            .frame(width: 44, height: 60)
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(.black.opacity(0.15)))
            .accessibilityHidden(true)
    }
}

@MainActor
enum SurfacePreviewCache {
    private static var images: [String: UIImage] = [:]

    static func image(_ surface: Surface, dark: Bool) -> UIImage {
        let key = "\(surface)-\(dark)"
        if let i = images[key] { return i }
        let size = CGSize(width: 88, height: 120)
        let layout = PitchLayout.fit(in: CGRect(origin: .zero, size: size))
        let image = SurfaceArt.image(surface: surface, dark: dark, size: size, layout: layout)
        images[key] = image
        return image
    }
}
