import Foundation

struct LeagueFixture: Codable, Equatable, Sendable {
    var home: String
    var away: String
    var homeGoals: Int?
    var awayGoals: Int?

    func involves(_ team: String) -> Bool { home == team || away == team }
}

struct LeagueRow: Equatable, Sendable {
    var team: String
    var played = 0
    var won = 0
    var drawn = 0
    var lost = 0
    var goalsFor = 0
    var goalsAgainst = 0

    var points: Int { won * 3 + drawn }
    var goalDifference: Int { goalsFor - goalsAgainst }
}

/// The Neighbourhood League: the eight teams meet twice each, fourteen rounds, three points for a win.
struct LeagueState: Codable, Equatable, Sendable {
    static let minuteOptions = [1, 2, 3]

    var seed: UInt64
    var playerTeam: String
    var level: RivalLevel
    var minutes: Int
    /// Fourteen rounds of four fixtures.
    var rounds: [[LeagueFixture]]
    var round = 0

    init(playerTeam: String, level: RivalLevel, minutes: Int, seed: UInt64) {
        self.seed = seed
        self.playerTeam = playerTeam
        self.level = level
        self.minutes = LeagueState.minuteOptions.contains(minutes) ? minutes : 2
        var rng = SeededRandom(seed: seed)
        var teams = Catalog.teams.map(\.id)
        for i in stride(from: teams.count - 1, to: 0, by: -1) {
            teams.swapAt(i, rng.int(i + 1))
        }
        rounds = LeagueState.schedule(teams)
    }

    /// Double round robin by the circle method: the first team stays put, the others rotate.
    /// The second half repeats the first with home and away swapped.
    static func schedule(_ teams: [String]) -> [[LeagueFixture]] {
        guard teams.count >= 2, teams.count.isMultiple(of: 2) else { return [] }
        var ring = teams
        var firstHalf: [[LeagueFixture]] = []
        let n = teams.count
        for r in 0..<(n - 1) {
            var fixtures: [LeagueFixture] = []
            for i in 0..<(n / 2) {
                let a = ring[i], b = ring[n - 1 - i]
                // Alternate who plays at home so nobody hosts every week.
                let swap = (i == 0) ? r.isMultiple(of: 2) : i.isMultiple(of: 2)
                fixtures.append(swap ? LeagueFixture(home: b, away: a) : LeagueFixture(home: a, away: b))
            }
            firstHalf.append(fixtures)
            let last = ring.removeLast()
            ring.insert(last, at: 1)
        }
        let secondHalf = firstHalf.map { $0.map { LeagueFixture(home: $0.away, away: $0.home) } }
        return firstHalf + secondHalf
    }

    var isOver: Bool { round >= rounds.count }

    /// The player's fixture this round.
    var playerFixture: LeagueFixture? {
        guard !isOver else { return nil }
        return rounds[round].first { $0.involves(playerTeam) }
    }

    var opponent: String? {
        guard let f = playerFixture else { return nil }
        return f.home == playerTeam ? f.away : f.home
    }

    /// Records the player's match, plays the other fixtures of the round and moves on.
    mutating func recordPlayerMatch(playerGoals: Int, rivalGoals: Int) {
        guard !isOver else { return }
        var rng = SeededRandom(seed: seed &+ UInt64(round + 1) &* 104_729)
        for i in rounds[round].indices {
            var f = rounds[round][i]
            if f.involves(playerTeam) {
                let playerHome = f.home == playerTeam
                f.homeGoals = max(0, playerHome ? playerGoals : rivalGoals)
                f.awayGoals = max(0, playerHome ? rivalGoals : playerGoals)
            } else {
                f.homeGoals = LeagueState.simulatedGoals(&rng, home: true)
                f.awayGoals = LeagueState.simulatedGoals(&rng, home: false)
            }
            rounds[round][i] = f
        }
        round += 1
    }

    /// A believable bottle-cap score: mostly 0 to 3, now and then more.
    static func simulatedGoals(_ rng: inout SeededRandom, home: Bool) -> Int {
        let table = home ? [0, 1, 1, 1, 2, 2, 2, 3, 3, 4] : [0, 0, 1, 1, 1, 2, 2, 3, 3, 4]
        return table[rng.int(table.count)]
    }

    /// Standings: points, then goal difference, then goals scored, then a fixed order so ties never shuffle.
    func table() -> [LeagueRow] {
        var rows = Dictionary(uniqueKeysWithValues: Catalog.teams.map { ($0.id, LeagueRow(team: $0.id)) })
        for f in rounds.joined() {
            guard let hg = f.homeGoals, let ag = f.awayGoals else { continue }
            rows[f.home, default: LeagueRow(team: f.home)].add(for: hg, against: ag)
            rows[f.away, default: LeagueRow(team: f.away)].add(for: ag, against: hg)
        }
        let order = Catalog.teams.map(\.id)
        return rows.values.sorted { a, b in
            if a.points != b.points { return a.points > b.points }
            if a.goalDifference != b.goalDifference { return a.goalDifference > b.goalDifference }
            if a.goalsFor != b.goalsFor { return a.goalsFor > b.goalsFor }
            return (order.firstIndex(of: a.team) ?? 0) < (order.firstIndex(of: b.team) ?? 0)
        }
    }

    /// The player's place in the table, from 1.
    var playerPosition: Int {
        (table().firstIndex { $0.team == playerTeam } ?? 0) + 1
    }

    var champion: String? { isOver ? table().first?.team : nil }

    var playerWon: Bool { champion == playerTeam }
}

private extension LeagueRow {
    mutating func add(for scored: Int, against conceded: Int) {
        played += 1
        goalsFor += scored
        goalsAgainst += conceded
        if scored > conceded {
            won += 1
        } else if scored == conceded {
            drawn += 1
        } else {
            lost += 1
        }
    }
}
