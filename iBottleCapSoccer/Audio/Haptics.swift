import CoreHaptics
import UIKit

/// Core Haptics where available, UIKit feedback generators otherwise.
@MainActor
final class Haptics {
    private var engine: CHHapticEngine?
    private let light = UIImpactFeedbackGenerator(style: .light)
    private let heavy = UIImpactFeedbackGenerator(style: .heavy)
    private let notify = UINotificationFeedbackGenerator()
    var enabled = true

    init() {
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return }
        engine = try? CHHapticEngine()
        engine?.isAutoShutdownEnabled = true
        engine?.resetHandler = { [weak self] in
            Task { @MainActor in try? self?.engine?.start() }
        }
    }

    private func playPattern(_ events: [CHHapticEvent]) -> Bool {
        guard let engine else { return false }
        do {
            try engine.start()
            let player = try engine.makePlayer(with: CHHapticPattern(events: events, parameters: []))
            try player.start(atTime: CHHapticTimeImmediate)
            return true
        } catch {
            return false
        }
    }

    private func transient(_ intensity: Float, _ sharpness: Float, at time: TimeInterval = 0) -> CHHapticEvent {
        CHHapticEvent(eventType: .hapticTransient, parameters: [
            CHHapticEventParameter(parameterID: .hapticIntensity, value: intensity),
            CHHapticEventParameter(parameterID: .hapticSharpness, value: sharpness),
        ], relativeTime: time)
    }

    /// A light tick for buttons and selections.
    func tap() {
        guard enabled else { return }
        if !playPattern([transient(0.35, 0.6)]) { light.impactOccurred(intensity: 0.5) }
    }

    /// Rising tension while pulling back: called at each power step.
    func tension(_ power: Double) {
        guard enabled else { return }
        let i = Float(0.15 + 0.6 * power)
        if !playPattern([transient(i, Float(0.3 + 0.5 * power))]) { light.impactOccurred(intensity: CGFloat(i)) }
    }

    /// The snap of the finger on release.
    func snap(_ power: Double) {
        guard enabled else { return }
        let i = Float(0.45 + 0.55 * power)
        if !playPattern([transient(i, 0.9)]) { heavy.impactOccurred(intensity: CGFloat(i)) }
    }

    /// An impact proportional to speed.
    func impact(speed: Double) {
        guard enabled, speed > 12 else { return }
        let i = Float(min(1, speed / 110))
        if !playPattern([transient(i, 0.7)]) { light.impactOccurred(intensity: CGFloat(i)) }
    }

    func goal() {
        guard enabled else { return }
        let events = [
            transient(1, 0.8),
            CHHapticEvent(eventType: .hapticContinuous, parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.7),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.3),
            ], relativeTime: 0.05, duration: 0.35),
            transient(0.9, 0.6, at: 0.45),
        ]
        if !playPattern(events) { notify.notificationOccurred(.success) }
    }

    func failure() {
        guard enabled else { return }
        if !playPattern([transient(0.6, 0.2), transient(0.4, 0.2, at: 0.12)]) { notify.notificationOccurred(.warning) }
    }
}
