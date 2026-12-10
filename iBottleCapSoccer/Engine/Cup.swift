import Foundation

struct CupResult: Codable, Equatable, Sendable {
    var home: String
    var away: String
    var homeGoals: Int
    var awayGoals: Int

    var winner: String { homeGoals >= awayGoals ? home : away }
}

/// The Neighbourhood Cup: an eight-team knockout (quarter-finals, semi-finals, final).
struct CupState: Codable, Equatable, Sendable {
    static let rounds = 3
    static let goalsToWin = 3

    var seed: UInt64
    var playerTeam: String
    /// Teams still in, in bracket order: entries 0–1 meet, 2–3 meet, and so on.
    var alive: [String]
    var round = 0
    var results: [[CupResult]] = []
    var eliminated = false
    var won = false

    init(playerTeam: String, seed: UInt64) {
        self.seed = seed
        self.playerTeam = playerTeam
        var rng = SeededRandom(seed: seed)
        var others = Catalog.teams.map(\.id).filter { $0 != playerTeam }
        for i in stride(from: others.count - 1, to: 0, by: -1) {
            others.swapAt(i, rng.int(i + 1))
        }
        alive = [playerTeam] + others
    }

    var isOver: Bool { eliminated || won }

    var opponent: String? {
        guard !isOver, let i = alive.firstIndex(of: playerTeam) else { return nil }
        let j = i.isMultiple(of: 2) ? i + 1 : i - 1
        return alive.indices.contains(j) ? alive[j] : nil
    }

    /// The rival grows stronger with every round.
    var level: RivalLevel {
        [RivalLevel.substitute, .starter, .star][min(round, 2)]
    }

    /// Records the player's match, plays the rest of the round and advances the bracket.
    mutating func recordPlayerMatch(playerGoals: Int, rivalGoals: Int) {
        guard !isOver, opponent != nil else { return }
        var rng = SeededRandom(seed: seed &+ UInt64(round + 1) &* 7919)
        var roundResults: [CupResult] = []
        var next: [String] = []
        for pair in stride(from: 0, to: alive.count, by: 2) {
            let a = alive[pair], b = alive[pair + 1]
            let result: CupResult
            if a == playerTeam || b == playerTeam {
                let playerHome = a == playerTeam
                result = CupResult(home: a, away: b,
                                   homeGoals: playerHome ? playerGoals : rivalGoals,
                                   awayGoals: playerHome ? rivalGoals : playerGoals)
            } else {
                let winnerGoals = CupState.goalsToWin
                let loserGoals = rng.int(CupState.goalsToWin)
                let homeWins = rng.int(2) == 0
                result = CupResult(home: a, away: b,
                                   homeGoals: homeWins ? winnerGoals : loserGoals,
                                   awayGoals: homeWins ? loserGoals : winnerGoals)
            }
            roundResults.append(result)
            next.append(result.winner)
        }
        results.append(roundResults)
        let playerWon = playerGoals > rivalGoals
        if !playerWon {
            eliminated = true
        } else if round == CupState.rounds - 1 {
            won = true
        }
        alive = next
        if !isOver { round += 1 }
    }
}
