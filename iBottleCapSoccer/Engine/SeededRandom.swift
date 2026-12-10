import Foundation

/// SplitMix64: small, fast and identical on every platform, which keeps seeded content
/// (daily challenge, cup draws, rival choices) the same on every device.
struct SeededRandom: RandomNumberGenerator, Codable, Equatable, Sendable {
    private(set) var state: UInt64

    init(seed: UInt64) {
        state = seed
    }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }

    /// Uniform value in [0, 1).
    mutating func unit() -> Double {
        Double(next() >> 11) / Double(1 << 53)
    }

    mutating func range(_ lo: Double, _ hi: Double) -> Double {
        lo + (hi - lo) * unit()
    }

    mutating func int(_ upperBound: Int) -> Int {
        guard upperBound > 0 else { return 0 }
        return Int(next() % UInt64(upperBound))
    }

    /// Symmetric value in [-amount, amount].
    mutating func jitter(_ amount: Double) -> Double {
        range(-amount, amount)
    }

    static func seed(year: Int, month: Int, day: Int) -> UInt64 {
        UInt64(year * 10_000 + month * 100 + day) &* 0x2545_F491_4F6C_DD1D
    }
}
