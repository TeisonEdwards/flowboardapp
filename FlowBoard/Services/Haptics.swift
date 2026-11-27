import UIKit

/// Vibration feedback. Haptics only work on a real iPhone; the simulator ignores them.
@MainActor
enum Haptics {
    /// A physical "tap". `intensity` goes from 0 to 1.
    static func tap(_ style: UIImpactFeedbackGenerator.FeedbackStyle = .medium, intensity: Double = 1) {
        UIImpactFeedbackGenerator(style: style).impactOccurred(intensity: intensity)
    }

    /// A short double-pulse for "you did it".
    static func success() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    /// A buzzy shake for "wrong".
    static func error() {
        UINotificationFeedbackGenerator().notificationOccurred(.error)
    }
}
