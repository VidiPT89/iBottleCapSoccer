import Foundation

/// Where a flick will go, worked out on a copy of the world: the cap's path up to the first thing
/// it touches, and a short stretch of the path of the piece it hits.
struct FlickPrediction: Equatable, Sendable {
    var capPath: [Vec2]
    /// Where the cap is when it first touches another piece, if it does.
    var contact: Vec2?
    var struckID: Int?
    var struckPath: [Vec2]

    static let maxSeconds = 2.5
    static let struckSeconds = 0.6
    /// Every how many physics steps a point is kept.
    static let sampleEvery = 3
}

extension World {
    func predict(_ id: Int, direction: Vec2, power: Double) -> FlickPrediction? {
        guard disc(id) != nil, power > 0 else { return nil }
        var w = self
        w.flick(id, direction: direction, power: power)
        var capPath: [Vec2] = [w.disc(id)?.pos ?? .zero]
        var contact: Vec2?
        var struck: Int?
        var struckPath: [Vec2] = []
        var afterContact = 0
        let maxSteps = Int(FlickPrediction.maxSeconds * World.stepsPerSecond)
        let struckSteps = Int(FlickPrediction.struckSeconds * World.stepsPerSecond)
        for step in 1...maxSteps {
            let events = w.step()
            if struck == nil {
                for e in events {
                    if case .discHit(let a, let b, _, _) = e, a == id || b == id {
                        struck = a == id ? b : a
                        contact = w.disc(id)?.pos
                        break
                    }
                    if case .crossedGoalLine(let crossing, _, _) = e, crossing == id { break }
                }
                if let p = w.disc(id)?.pos, step % FlickPrediction.sampleEvery == 0 || struck != nil { capPath.append(p) }
                if let s = struck, let p = w.disc(s)?.pos { struckPath.append(p) }
            } else if let s = struck, let p = w.disc(s)?.pos {
                afterContact += 1
                if afterContact % FlickPrediction.sampleEvery == 0 { struckPath.append(p) }
                if afterContact >= struckSteps { break }
            }
            if w.isSettled { break }
        }
        return FlickPrediction(capPath: capPath, contact: contact, struckID: struck, struckPath: struckPath)
    }
}
