import SwiftUI

/// The Neighbourhood Cup: pick a team, then play through the bracket.
struct CupView: View {
    @Environment(AppModel.self) private var app
    @Environment(Navigator.self) private var nav

    var body: some View {
        ZStack {
            ScreenBackground()
            ScrollView {
                VStack(spacing: 20) {
                    if let cup = app.save.cup, !cup.isOver {
                        running(cup)
                    } else {
                        if let cup = app.save.cup { finished(cup) }
                        newCup
                    }
                }
                .frame(maxWidth: 720)
                .padding(20)
                .frame(maxWidth: .infinity)
            }
        }
        .screenTitle(app.t(.cup))
    }

    private var newCup: some View {
        @Bindable var model = app
        return VStack(alignment: .leading, spacing: 14) {
            SectionTitle(text: app.t(.cupPickTeam))
            TeamPicker(selection: $model.save.teamID)
            PrimaryButton(title: app.t(.cupNew), systemImage: "trophy.fill") {
                model.save.cup = CupState(playerTeam: app.save.teamID, seed: UInt64.random(in: 1...UInt64.max))
            }
            .accessibilityIdentifier("newCup")
        }
    }

    private func finished(_ cup: CupState) -> some View {
        VStack(spacing: 10) {
            Image(systemName: cup.won ? "trophy.fill" : "flag.slash.fill")
                .font(.system(size: 54, weight: .bold))
                .foregroundStyle(cup.won ? Palette.amber : Palette.muted)
            Text(app.t(cup.won ? .cupChampion : .cupOut))
                .font(.rounded(.title))
                .foregroundStyle(Palette.ink)
            if cup.won, let gold = Catalog.cap("goldTrophy") {
                CapView(design: gold, size: 70)
            }
            BracketView(cup: cup)
        }
        .frame(maxWidth: .infinity)
        .card()
    }

    private func running(_ cup: CupState) -> some View {
        VStack(spacing: 16) {
            VStack(spacing: 6) {
                Text(Strings.cupRound(cup.round, app.language))
                    .font(.rounded(.title2))
                    .foregroundStyle(Palette.ink)
                Text(app.f(.cupRivalLevel, Strings.level(cup.level, app.language)))
                    .font(.rounded(.subheadline, weight: .semibold))
                    .foregroundStyle(Palette.muted)
            }
            if let rival = cup.opponent {
                let opp = Catalog.team(rival)
                HStack(spacing: 18) {
                    teamBadge(Catalog.team(cup.playerTeam), design: app.playerCap)
                    Text(app.t(.vs)).font(.rounded(.title3)).foregroundStyle(Palette.muted)
                    teamBadge(opp, design: opp.capDesign)
                }
                PrimaryButton(title: app.f(.cupPlay, opp.name), systemImage: "play.fill") {
                    let launch = MatchLaunch.make(mode: .cup, app: app, awayTeam: rival, level: cup.level)
                    nav.go(.match(launch), rulesFor: .cup, app: app)
                }
                .accessibilityIdentifier("cupPlay")
            }
            BracketView(cup: cup)
        }
        .card(padding: 18)
    }

    private func teamBadge(_ team: Team, design: CapDesign) -> some View {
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

/// The bracket: three columns of ties, with results where already played.
private struct BracketView: View {
    @Environment(AppModel.self) private var app
    let cup: CupState

    var body: some View {
        HStack(alignment: .center, spacing: 8) {
            ForEach(0..<CupState.rounds, id: \.self) { round in
                VStack(spacing: 8) {
                    Text(Strings.cupRound(round, app.language))
                        .font(.rounded(.caption2, weight: .bold))
                        .foregroundStyle(Palette.muted)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                    ForEach(Array(ties(round).enumerated()), id: \.offset) { _, tie in
                        TieView(tie: tie, player: cup.playerTeam)
                    }
                }
                .frame(maxWidth: .infinity)
            }
        }
        .padding(.top, 6)
    }

    private struct Tie {
        var home: String?
        var away: String?
        var result: CupResult?
    }

    private func ties(_ round: Int) -> [Tie] {
        if round < cup.results.count {
            return cup.results[round].map { Tie(home: $0.home, away: $0.away, result: $0) }
        }
        let count = 4 >> round
        if round == cup.results.count && !cup.isOver {
            return stride(from: 0, to: cup.alive.count, by: 2).map { Tie(home: cup.alive[$0], away: cup.alive[$0 + 1]) }
        }
        return Array(repeating: Tie(), count: count)
    }

    private struct TieView: View {
        let tie: Tie
        let player: String

        var body: some View {
            VStack(spacing: 2) {
                row(tie.home, goals: tie.result?.homeGoals)
                row(tie.away, goals: tie.result?.awayGoals)
            }
            .padding(6)
            .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Palette.background))
        }

        private func row(_ id: String?, goals: Int?) -> some View {
            HStack(spacing: 4) {
                if let id {
                    let team = Catalog.team(id)
                    Circle().fill(Palette.hex(team.primary)).frame(width: 8, height: 8)
                    Text(team.code)
                        .font(.rounded(.caption2, weight: id == player ? .heavy : .semibold))
                        .foregroundStyle(id == player ? Palette.accent : Palette.ink)
                } else {
                    Text("—").font(.caption2).foregroundStyle(Palette.muted)
                }
                Spacer(minLength: 0)
                if let goals {
                    Text("\(goals)").font(.rounded(.caption2, weight: .bold)).foregroundStyle(Palette.ink)
                }
            }
        }
    }
}
