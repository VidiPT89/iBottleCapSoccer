import AVFoundation

/// Every sound in the game is synthesised at launch; there are no audio files.
enum SoundKind: CaseIterable {
    case clinkSoft, clinkMid, clinkHard
    case board, post, flick, whistle, cheer, psst, tap, flip, miss
}

@MainActor
final class Synth {
    private let engine = AVAudioEngine()
    private var players: [AVAudioPlayerNode] = []
    private var buffers: [SoundKind: [AVAudioPCMBuffer]] = [:]
    private var next = 0
    private var started = false
    private var rng = SystemRandomNumberGenerator()
    private let format: AVAudioFormat?
    private static let sampleRate = 44_100.0

    var enabled = true
    var volume: Float = 0.8 {
        didSet { engine.mainMixerNode.outputVolume = volume }
    }

    init() {
        format = AVAudioFormat(standardFormatWithSampleRate: Synth.sampleRate, channels: 1)
        guard let format else { return }
        for _ in 0..<10 {
            let p = AVAudioPlayerNode()
            engine.attach(p)
            engine.connect(p, to: engine.mainMixerNode, format: format)
            players.append(p)
        }
        for kind in SoundKind.allCases {
            buffers[kind] = (0..<3).compactMap { variant in render(kind, variant: variant) }
        }
    }

    private func start() {
        guard !started else { return }
        do {
            // Ambient: mixes with other audio and respects the silent switch.
            try AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default)
            try AVAudioSession.sharedInstance().setActive(true)
            engine.mainMixerNode.outputVolume = volume
            try engine.start()
            started = true
        } catch {
            started = false
        }
    }

    func play(_ kind: SoundKind, gain: Float = 1) {
        guard enabled, volume > 0, let variants = buffers[kind], !variants.isEmpty else { return }
        start()
        guard started, engine.isRunning else { return }
        let player = players[next]
        next = (next + 1) % players.count
        let buffer = variants[Int.random(in: 0..<variants.count, using: &rng)]
        player.stop()
        player.volume = min(1, gain * Float.random(in: 0.88...1.0, using: &rng))
        player.scheduleBuffer(buffer, at: nil, options: [])
        player.play()
    }

    /// A metallic clink whose pitch and loudness follow the impact speed.
    func clink(speed: Double) {
        let kind: SoundKind = speed > 70 ? .clinkHard : speed > 30 ? .clinkMid : .clinkSoft
        play(kind, gain: Float(min(1, 0.25 + speed / 110)))
    }

    // MARK: Synthesis

    private func render(_ kind: SoundKind, variant: Int) -> AVAudioPCMBuffer? {
        guard let format else { return nil }
        let detune = 1 + (Double(variant) - 1) * 0.05
        let sr = Synth.sampleRate
        let duration: Double
        switch kind {
        case .cheer: duration = 1.6
        case .whistle: duration = 0.55
        case .psst: duration = 0.5
        case .post: duration = 0.5
        case .miss: duration = 0.45
        default: duration = 0.22
        }
        let count = Int(duration * sr)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(count)),
              let data = buffer.floatChannelData?[0] else { return nil }
        buffer.frameLength = AVAudioFrameCount(count)
        var noise = SeededRandom(seed: UInt64(variant * 977 + kind.hashSeed))
        var low = 0.0, high = 0.0, previous = 0.0
        for i in 0..<count {
            let t = Double(i) / sr
            let white = noise.range(-1, 1)
            var s = 0.0
            switch kind {
            case .clinkSoft, .clinkMid, .clinkHard:
                let base = (kind == .clinkHard ? 2_350.0 : kind == .clinkMid ? 2_650.0 : 3_000.0) * detune
                let decay = kind == .clinkHard ? 26.0 : 34.0
                for (ratio, amp) in [(1.0, 0.6), (2.76, 0.3), (5.4, 0.18), (8.93, 0.08)] {
                    s += sin(2 * .pi * base * ratio * t) * amp * exp(-t * decay * ratio.squareRoot())
                }
                s += white * exp(-t * 900) * 0.5
            case .board:
                low += (white - low) * 0.08
                s = sin(2 * .pi * 115 * detune * t) * exp(-t * 30) * 0.8 + low * exp(-t * 45) * 1.6
            case .post:
                let base = 980.0 * detune
                s = (sin(2 * .pi * base * t) * 0.55 + sin(2 * .pi * base * 2.41 * t) * 0.25) * exp(-t * 7)
                s += white * exp(-t * 600) * 0.4
            case .flick:
                high = 0.6 * (high + white - previous)
                s = high * exp(-t * 160) * 0.9 + sin(2 * .pi * 420 * detune * t) * exp(-t * 60) * 0.35
            case .whistle:
                let trill = sin(2 * .pi * 28 * t) * 90
                let env = min(1, t * 40) * (t < duration - 0.08 ? 1 : max(0, (duration - t) / 0.08))
                s = sin(2 * .pi * (2_850 * detune + trill) * t) * env * 0.45 + white * 0.04 * env
            case .cheer:
                low += (white - low) * 0.12
                high = 0.7 * (high + low - previous)
                let swell = sin(.pi * min(1, t / duration)) * (0.8 + 0.2 * sin(2 * .pi * 3.1 * t))
                s = (low * 0.7 + high * 0.6) * swell * 1.4
            case .psst:
                high = 0.85 * (high + white - previous)
                let env = exp(-t * 7) * min(1, t * 200)
                s = high * env * 0.7 + sin(2 * .pi * 180 * t) * exp(-t * 40) * 0.5 * (t < 0.03 ? 1 : 0.3)
            case .tap:
                s = sin(2 * .pi * 1_600 * detune * t) * exp(-t * 120) * 0.35
            case .flip:
                s = (white * exp(-t * 300) + sin(2 * .pi * 700 * t) * exp(-t * 90)) * 0.45
            case .miss:
                let f = 520 * detune * (1 - t * 0.6)
                s = sin(2 * .pi * f * t) * exp(-t * 6) * 0.35
            }
            previous = kind == .cheer ? low : white
            data[i] = Float(max(-1, min(1, s)))
        }
        return buffer
    }
}

private extension SoundKind {
    var hashSeed: Int {
        switch self {
        case .clinkSoft: return 1
        case .clinkMid: return 2
        case .clinkHard: return 3
        case .board: return 4
        case .post: return 5
        case .flick: return 6
        case .whistle: return 7
        case .cheer: return 8
        case .psst: return 9
        case .tap: return 10
        case .flip: return 11
        case .miss: return 12
        }
    }
}
