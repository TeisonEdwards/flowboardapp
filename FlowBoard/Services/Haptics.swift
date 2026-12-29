import UIKit

/// Vibration feedback. Haptics only work on a real iPhone; the simulator ignores them.
@MainActor
enum Haptics {
    /// A physical "tap". `intensity` goes from 0 to 1.
    static func tap(_ style: UIImpactFeedbackGenerator.FeedbackStyle = .medium, intensity: Double = 1) {
        let generator = impactGenerators[style] ?? UIImpactFeedbackGenerator(style: style)
        impactGenerators[style] = generator
        generator.impactOccurred(intensity: intensity)
        // Keep the vibration motor ready so the next tap fires with no lag.
        generator.prepare()
    }

    /// One reusable generator per style (creating a new one each time adds latency).
    private static var impactGenerators: [UIImpactFeedbackGenerator.FeedbackStyle: UIImpactFeedbackGenerator] = [:]

    /// One reusable generator for success/error (a fresh, unprepared one has to
    /// wake the Taptic Engine first, which delays the buzz noticeably).
    private static let notificationGenerator = UINotificationFeedbackGenerator()

    /// Wake the Taptic Engine ahead of an expected `success()`/`error()` so it
    /// fires instantly. The engine only stays warm for a few seconds, so call
    /// this right before the moment it's likely needed.
    static func prepareNotification() {
        notificationGenerator.prepare()
    }

    /// A short double-pulse for "you did it".
    static func success() {
        notificationGenerator.notificationOccurred(.success)
    }

    /// A buzzy shake for "wrong".
    static func error() {
        notificationGenerator.notificationOccurred(.error)
    }
}
