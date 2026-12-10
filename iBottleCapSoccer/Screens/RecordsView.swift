import SwiftUI

struct RecordsView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var visible = false

    var body: some View {
        let r = app.save.records
        let d = app.save.daily
        ZStack {
            ScreenBackground()
            ScrollView {
                VStack(spacing: 20) {
                    if r.matches == 0 && r.twoPlayerMatches == 0 {
                        Text(app.t(.recEmpty))
                            .font(.rounded(.headline, weight: .semibold))
                            .foregroundStyle(Palette.muted)
                            .frame(maxWidth: .infinity)
                            .card()
                            .accessibilityIdentifier("recordsEmpty")
                    }
                    section(app.t(.recSectionMatches), tiles: [
                        (app.t(.recMatches), "\(r.matches)", "sportscourt.fill"),
                        (app.t(.recWins), "\(r.wins)", "checkmark.seal.fill"),
                        (app.t(.recDraws), "\(r.draws)", "equal.circle.fill"),
                        (app.t(.recLosses), "\(r.losses)", "xmark.seal.fill"),
                        (app.t(.recWinRate), "\(r.winRate)%", "percent"),
                        (app.t(.recGoalsFor), "\(r.goalsFor)", "soccerball"),
                        (app.t(.recGoalsAgainst), "\(r.goalsAgainst)", "shield.lefthalf.filled"),
                        (app.t(.recBestRun), "\(r.bestRun)", "flame.fill"),
                        (app.t(.recCleanSheets), "\(r.cleanSheets)", "lock.shield.fill"),
                    ], offset: 0)
                    section(app.t(.recSectionMore), tiles: [
                        (app.t(.recCups), "\(r.cupsWon)", "trophy.fill"),
                        (app.t(.recLeagues), "\(r.leaguesWon)", "list.number"),
                        (app.t(.recPuzzleStars), "\(app.save.totalPuzzleStars)/\(Puzzles.count * 3)", "star.fill"),
                        (app.t(.recDailyStreak), "\(d.currentStreak(today: app.today))", "calendar"),
                        (app.t(.recDailyBest), "\(d.bestStreak)", "calendar.badge.checkmark"),
                        (app.t(.recDailyDone), "\(d.completed)", "checkmark.circle.fill"),
                        (app.t(.recBestShot), app.f(.speedKmh, MatchController.kmh(r.bestShot)), "bolt.fill"),
                        (app.t(.recTwoPlayer), "\(r.twoPlayerMatches)", "person.2.fill"),
                        (app.t(.recCaps), "\(app.save.unlockedCaps.count)/\(Catalog.caps.count)", "circle.hexagongrid.fill"),
                    ], offset: 9)
                }
                .frame(maxWidth: 720)
                .padding(20)
                .frame(maxWidth: .infinity)
            }
        }
        .screenTitle(app.t(.records))
        .onAppear { visible = true }
    }

    private func section(_ title: String, tiles: [(String, String, String)], offset: Int) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionTitle(text: title)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 12)], spacing: 12) {
                ForEach(Array(tiles.enumerated()), id: \.offset) { i, tile in
                    VStack(alignment: .leading, spacing: 8) {
                        Image(systemName: tile.2)
                            .foregroundStyle(Palette.accent)
                            .font(.rounded(.title3))
                        Text(tile.1)
                            .font(.rounded(.title))
                            .foregroundStyle(Palette.ink)
                            .contentTransition(.numericText())
                        Text(tile.0)
                            .font(.rounded(.caption, weight: .semibold))
                            .foregroundStyle(Palette.muted)
                            .lineLimit(2)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .card(padding: 14)
                    .accessibilityElement(children: .combine)
                    .staggeredEntrance(offset + i, visible: visible, reduceMotion: reduceMotion)
                }
            }
        }
    }
}
