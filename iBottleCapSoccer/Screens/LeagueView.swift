import SwiftUI

/// The Neighbourhood League: a season of fourteen rounds with a live table.
struct LeagueView: View {
    @Environment(AppModel.self) private var app
    @Environment(Navigator.self) private var nav
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var level: RivalLevel = .starter
    @State private var minutes = 2
    @State private var confirmQuit = false
    @State private var visible = false

    var body: some View {
        ZStack {
            ScreenBackground()
            ScrollView {
                VStack(spacing: 20) {
                    if let league = app.save.league, !league.isOver {
                        running(league)
                            .staggeredEntrance(0, visible: visible, reduceMotion: reduceMotion)
                        LeagueTable(league: league)
                            .staggeredEntrance(1, visible: visible, reduceMotion: reduceMotion)
                        if league.round > 0 {
                            results(league, round: league.round - 1)
                                .staggeredEntrance(2, visible: visible, reduceMotion: reduceMotion)
                        }
                        Button(role: .destructive) {
                            confirmQuit = true
                        } label: {
                            Text(app.t(.leagueQuit))
                                .font(.rounded(.subheadline, weight: .bold))
                                .frame(maxWidth: .infinity, minHeight: 44)
                        }
                        .accessibilityIdentifier("leagueQuit")
                    } else {
                        if let league = app.save.league {
                            finished(league)
                            LeagueTable(league: league)
                        }
                        newSeason
                    }
                }
                .frame(maxWidth: 720)
                .padding(20)
                .frame(maxWidth: .infinity)
            }
        }
        .screenTitle(app.t(.modeLeague))
        .onAppear {
            visible = true
            level = app.save.league?.level ?? app.save.preferences.level
            minutes = app.save.league?.minutes ?? 2
        }
        .confirmationDialog(app.t(.leagueQuit), isPresented: $confirmQuit, titleVisibility: .visible) {
            Button(app.t(.leagueQuit), role: .destructive) {
                if app.save.resume?.mode == .league { app.save.resume = nil }
                app.save.league = nil
            }
            Button(app.t(.cancel), role: .cancel) {}
        } message: {
            Text(app.t(.leagueQuitConfirm))
        }
    }

    private var newSeason: some View {
        @Bindable var model = app
        return VStack(alignment: .leading, spacing: 14) {
            SectionTitle(text: app.t(.cupPickTeam))
            TeamPicker(selection: $model.save.teamID)
            SectionTitle(text: app.t(.level))
            ChipPicker(options: RivalLevel.allCases, selection: $level) { level, _ in
                HStack(spacing: 6) {
                    ForEach(0..<level.stars, id: \.self) { _ in
                        Image(systemName: "star.fill").font(.caption2).foregroundStyle(Palette.amber)
                    }
                    Text(Strings.level(level, app.language))
                        .font(.rounded(.subheadline, weight: .bold))
                        .foregroundStyle(Palette.ink)
                }
            }
            SectionTitle(text: app.t(.leagueMatchLength))
            ChipPicker(options: LeagueState.minuteOptions, selection: $minutes) { m, _ in
                Text(app.f(.halves, m)).font(.rounded(.subheadline, weight: .bold)).foregroundStyle(Palette.ink)
            }
            PrimaryButton(title: app.t(.leagueNew), systemImage: "list.number") {
                model.save.league = LeagueState(playerTeam: app.save.teamID, level: level, minutes: minutes,
                                                seed: UInt64.random(in: 1...UInt64.max))
            }
            .accessibilityIdentifier("newLeague")
        }
    }

    private func finished(_ league: LeagueState) -> some View {
        VStack(spacing: 10) {
            Image(systemName: league.playerWon ? "trophy.fill" : "flag.checkered")
                .font(.system(size: 54, weight: .bold))
                .foregroundStyle(league.playerWon ? Palette.amber : Palette.muted)
            Text(app.t(league.playerWon ? .leagueChampion : .leagueSeasonOver))
                .font(.rounded(.title))
                .foregroundStyle(Palette.ink)
            if !league.playerWon {
                Text(app.f(.leagueFinished, league.playerPosition))
                    .font(.rounded(.headline, weight: .semibold))
                    .foregroundStyle(Palette.muted)
            }
            if league.playerWon, let gold = Catalog.cap("goldDiamond") {
                CapView(design: gold, size: 70)
            }
        }
        .frame(maxWidth: .infinity)
        .card()
    }

    private func running(_ league: LeagueState) -> some View {
        VStack(spacing: 16) {
            VStack(spacing: 6) {
                Text(app.f(.leagueRound, league.round + 1, league.rounds.count))
                    .font(.rounded(.title2))
                    .foregroundStyle(Palette.ink)
                Text(app.f(.cupRivalLevel, Strings.level(league.level, app.language)))
                    .font(.rounded(.subheadline, weight: .semibold))
                    .foregroundStyle(Palette.muted)
            }
            if let rival = league.opponent {
                let opp = Catalog.team(rival)
                HStack(spacing: 18) {
                    badge(Catalog.team(league.playerTeam), design: app.playerCap)
                    Text(app.t(.vs)).font(.rounded(.title3)).foregroundStyle(Palette.muted)
                    badge(opp, design: opp.capDesign)
                }
                PrimaryButton(title: app.f(.cupPlay, opp.name), systemImage: "play.fill") {
                    let launch = MatchLaunch.make(mode: .league, app: app, awayTeam: rival, level: league.level)
                    nav.go(.match(launch), rulesFor: .league, app: app)
                }
                .accessibilityIdentifier("leaguePlay")
            }
        }
        .frame(maxWidth: .infinity)
        .card(padding: 18)
    }

    private func results(_ league: LeagueState, round: Int) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionTitle(text: app.f(.leagueResults, round + 1))
            ForEach(Array(league.rounds[round].enumerated()), id: \.offset) { _, f in
                HStack(spacing: 8) {
                    teamLine(f.home, player: league.playerTeam, alignment: .trailing)
                    Text("\(f.homeGoals ?? 0) – \(f.awayGoals ?? 0)")
                        .font(.rounded(.subheadline))
                        .monospacedDigit()
                        .foregroundStyle(Palette.ink)
                        .frame(width: 56)
                    teamLine(f.away, player: league.playerTeam, alignment: .leading)
                }
                .accessibilityElement(children: .combine)
            }
        }
        .card(padding: 14)
    }

    private func teamLine(_ id: String, player: String, alignment: Alignment) -> some View {
        let team = Catalog.team(id)
        return Text(team.name)
            .font(.rounded(.caption, weight: id == player ? .heavy : .semibold))
            .foregroundStyle(id == player ? Palette.accent : Palette.ink)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .frame(maxWidth: .infinity, alignment: alignment)
    }

    private func badge(_ team: Team, design: CapDesign) -> some View {
        VStack(spacing: 6) {
            CapView(design: design, size: 62)
            Text(team.name)
                .font(.rounded(.caption, weight: .bold))
                .foregroundStyle(Palette.ink)
                .multilineTextAlignment(.center)
                .lineLimit(2)
        }
        .frame(maxWidth: 130)
    }
}

/// The standings, with the player's team highlighted.
private struct LeagueTable: View {
    @Environment(AppModel.self) private var app
    let league: LeagueState

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            SectionTitle(text: app.t(.leagueTable))
            header
            ForEach(Array(league.table().enumerated()), id: \.element.team) { i, row in
                line(position: i + 1, row: row)
            }
        }
        .card(padding: 14)
        .accessibilityIdentifier("leagueTable")
    }

    private var header: some View {
        HStack(spacing: 4) {
            Text("#").frame(width: 22, alignment: .leading)
            Text(app.t(.colTeam)).frame(maxWidth: .infinity, alignment: .leading)
            ForEach([L.colPlayed, .colWon, .colDrawn, .colLost, .colGoalDiff], id: \.self) { key in
                Text(app.t(key)).frame(width: 26)
            }
            Text(app.t(.colPoints)).frame(width: 32)
        }
        .font(.rounded(.caption2, weight: .bold))
        .foregroundStyle(Palette.muted)
        .accessibilityHidden(true)
    }

    private func line(position: Int, row: LeagueRow) -> some View {
        let team = Catalog.team(row.team)
        let mine = row.team == league.playerTeam
        return HStack(spacing: 4) {
            Text("\(position)").frame(width: 22, alignment: .leading)
            HStack(spacing: 6) {
                Circle().fill(Palette.hex(team.primary)).frame(width: 9, height: 9)
                Text(team.name).lineLimit(1).minimumScaleFactor(0.7)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Text("\(row.played)").frame(width: 26)
            Text("\(row.won)").frame(width: 26)
            Text("\(row.drawn)").frame(width: 26)
            Text("\(row.lost)").frame(width: 26)
            Text(row.goalDifference > 0 ? "+\(row.goalDifference)" : "\(row.goalDifference)").frame(width: 26)
            Text("\(row.points)").frame(width: 32).fontWeight(.heavy)
        }
        .font(.rounded(.caption, weight: mine ? .heavy : .semibold))
        .monospacedDigit()
        .foregroundStyle(mine ? Palette.accent : Palette.ink)
        .padding(.vertical, 5)
        .padding(.horizontal, 4)
        .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(mine ? Palette.accent.opacity(0.12) : .clear))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(position). \(team.name), \(row.points) \(app.t(.colPoints)), \(row.won)-\(row.drawn)-\(row.lost)")
    }
}
