import Foundation

struct RivalPlan: Equatable, Sendable {
    var capID: Int
    var direction: Vec2
    var power: Double
}

/// The rival plays by the same rules and the same physics as the player: it tries candidate
/// flicks on a copy of the world and keeps the best. Difficulty comes only from how many
/// candidates it tries and from aim and power error, never from cheating.
enum Rival {
    // MARK: Match

    static func planMatchFlick(world: World, side: Side, level: RivalLevel, rng: inout SeededRandom) -> RivalPlan? {
        let caps = world.discs.filter { $0.kind == .cap && $0.side == side }
        guard let ball = world.ball, !caps.isEmpty else { return nil }
        let attackGoal = Vec2(0, Arena.halfLength * side.attackDirection)
        let targets = [attackGoal, attackGoal + Vec2(-5, 0), attackGoal + Vec2(5, 0),
                       Vec2(-Arena.halfWidth + 4, ball.pos.y + 14 * side.attackDirection),
                       Vec2(Arena.halfWidth - 4, ball.pos.y + 14 * side.attackDirection)]
        let ordered = caps.sorted { $0.pos.distance(to: ball.pos) < $1.pos.distance(to: ball.pos) }

        var candidates: [RivalPlan] = []
        for cap in ordered {
            for target in targets {
                let ghost = ball.pos - (target - ball.pos).normalized * (cap.radius + ball.radius)
                let dir = ghost - cap.pos
                guard dir.dot(target - ball.pos) > 0 else { continue }
                for power in [0.7, 1.0, 0.45] {
                    candidates.append(RivalPlan(capID: cap.id, direction: dir.normalized, power: power))
                }
            }
        }
        while candidates.count < level.candidates * 2 {
            let cap = ordered[rng.int(min(ordered.count, 3))]
            let base = (ball.pos - cap.pos).angle
            candidates.append(RivalPlan(capID: cap.id, direction: .fromAngle(base + rng.jitter(0.6)),
                                        power: rng.range(0.35, 1.0)))
        }
        let pool = Array(candidates.prefix(level.candidates))
        let best = pickBest(pool, level: level, rng: &rng) { plan in
            evaluateMatch(world: world, side: side, plan: plan)
        }
        return best.map { applyError($0, level: level, rng: &rng) }
    }

    static func evaluateMatch(world: World, side: Side, plan: RivalPlan) -> Double {
        var w = world
        w.flick(plan.capID, direction: plan.direction, power: plan.power)
        let dir = side.attackDirection
        for step in 0..<Int(MatchEngine.maxTurnSeconds * World.stepsPerSecond) {
            for e in w.step() {
                if case .crossedGoalLine(let id, let goal, _) = e, id == Lineup.ballID {
                    return goal == side.other ? 10_000 - Double(step) : -20_000
                }
            }
            if w.isSettled { break }
        }
        guard let ball = w.ball else { return -1_000 }
        let ownGoal = Vec2(0, -Arena.halfLength * dir)
        var score = ball.pos.y * dir * 3
        score -= max(0, 34 - ball.pos.distance(to: ownGoal)) * 6
        let rivals = w.discs.filter { $0.kind == .cap && $0.side == side.other }
        if let nearest = rivals.map({ $0.pos.distance(to: ball.pos) }).min() {
            let danger = ball.pos.y * dir < 0 ? 3.0 : 1.0
            score -= max(0, 16 - nearest) * danger
        }
        if let keeper = w.discs.first(where: { $0.isKeeper && $0.side == side }) {
            score -= keeper.pos.distance(to: ownGoal) * 0.8
        }
        return score
    }

    // MARK: Classic

    static func planClassicFlick(engine: ClassicEngine, side: Side, level: RivalLevel, rng: inout SeededRandom) -> RivalPlan? {
        var candidates: [RivalPlan] = []
        for id in ClassicEngine.capIDs(side) {
            guard let cap = engine.world.disc(id), let gate = engine.gate(for: id) else { continue }
            let mid = (gate.0 + gate.1) / 2
            let base = (mid - cap.pos).angle
            for k in -3...3 {
                for power in [0.35, 0.5, 0.65, 0.85] {
                    candidates.append(RivalPlan(capID: id, direction: .fromAngle(base + Double(k) * 0.05), power: power))
                }
            }
        }
        for i in stride(from: candidates.count - 1, to: 0, by: -1) { candidates.swapAt(i, rng.int(i + 1)) }
        var pool = Array(candidates.prefix(max(level.candidates, 12)))
        while pool.count < level.candidates {
            let id = ClassicEngine.capIDs(side)[rng.int(3)]
            pool.append(RivalPlan(capID: id, direction: .fromAngle(rng.range(-.pi, .pi)), power: rng.range(0.3, 1)))
        }
        let best = pickBest(pool, level: level, rng: &rng) { plan in
            var e = engine
            guard e.flick(plan.capID, direction: plan.direction, power: plan.power) else { return -10_000 }
            for event in e.runUntilIdle(maxSeconds: 8) {
                guard case .classic(let verdict, _) = event else { continue }
                switch verdict {
                case .goal: return 10_000
                case .touched, .missedGap: return -5_000
                case .validPass:
                    let p = e.world.disc(plan.capID)?.pos ?? .zero
                    return 100 + p.y * side.attackDirection * 4 - abs(p.x) * 0.8
                }
            }
            return -5_000
        }
        return best.map { applyError($0, level: level, rng: &rng) }
    }

    // MARK: Penalties

    static func planPenalty(world: World, level: RivalLevel, rng: inout SeededRandom) -> RivalPlan? {
        guard let ball = world.ball, world.disc(PenaltyEngine.shooterID) != nil else { return nil }
        var candidates: [RivalPlan] = []
        let cap = world.disc(PenaltyEngine.shooterID)?.pos ?? .zero
        for k in 0..<9 {
            let target = Vec2(-6.4 + Double(k) * 1.6, Arena.halfLength + 2)
            let ghost = ball.pos - (target - ball.pos).normalized * (Disc.capRadius + Disc.ballRadius)
            for power in [0.6, 0.8, 1.0] {
                candidates.append(RivalPlan(capID: PenaltyEngine.shooterID, direction: (ghost - cap).normalized, power: power))
            }
        }
        let best = pickBest(Array(candidates.prefix(max(level.candidates, 9))), level: level, rng: &rng) { plan in
            var w = world
            w.flick(plan.capID, direction: plan.direction, power: plan.power)
            for _ in 0..<Int(PenaltyEngine.maxKickSeconds * World.stepsPerSecond) {
                for e in w.step() {
                    if case .crossedGoalLine(let id, let goal, _) = e, id == Lineup.ballID, goal == .away {
                        return 1_000
                    }
                }
                if w.isSettled { break }
            }
            return -(w.ball?.pos.distance(to: Vec2(0, Arena.halfLength)) ?? 100)
        }
        return best.map { applyError($0, level: level, rng: &rng) }
    }

    /// Where the rival keeper stands. Better rivals cover the corners more often.
    static func keeperX(level: RivalLevel, rng: inout SeededRandom) -> Double {
        let limit = PenaltyEngine.keeperLimit
        switch level {
        case .substitute: return rng.jitter(limit * 0.4)
        case .starter: return rng.jitter(limit * 0.75)
        case .star: return rng.jitter(limit)
        }
    }

    // MARK: Shared

    private static func pickBest(_ pool: [RivalPlan], level: RivalLevel, rng: inout SeededRandom,
                                 score: (RivalPlan) -> Double) -> RivalPlan? {
        let scored = pool.map { ($0, score($0)) }.sorted { $0.1 > $1.1 }
        guard let first = scored.first else { return nil }
        // The weakest rival sometimes settles for one of its top three ideas.
        if level == .substitute && scored.count > 2 && rng.unit() < 0.35 {
            return scored[rng.int(3)].0
        }
        return first.0
    }

    private static func applyError(_ plan: RivalPlan, level: RivalLevel, rng: inout SeededRandom) -> RivalPlan {
        var p = plan
        p.direction = plan.direction.rotated(by: rng.jitter(level.aimError))
        p.power = (plan.power * (1 + rng.jitter(level.powerError))).clamped(0.15, 1)
        return p
    }
}
