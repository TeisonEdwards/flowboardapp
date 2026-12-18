import SwiftUI

/// Which "page" is on screen. Think of it as the current URL route.
enum Screen: Equatable {
    case start
    case level(Level)
}

/// The one piece of app-wide state. Any view that reads a property here
/// redraws automatically when it changes (like a reactive store / React state).
@MainActor
@Observable
final class GameState {
    var screen: Screen = .start

    /// How far through the *current* level the player is, from 0 to 1.
    /// Levels update this as the player makes progress.
    var levelProgress: Double = 0

    /// True once the last level is beaten. The final level stays on screen and
    /// shows "AUTHENTICATION COMPLETE"; any tap then goes back to the boot screen.
    var isGameComplete = false

    /// Whether the level on screen is the last one in `Level.allCases`.
    var isOnLastLevel: Bool {
        guard case .level(let current) = screen else { return false }
        return Level(rawValue: current.rawValue + 1) == nil
    }

    /// While true, `RootView` covers everything with plain background grey.
    private(set) var isBlank = false

    // MARK: - Navigation

    /// Hard cut between screens: the screen goes plain grey for `blankFor`
    /// seconds, then `change` runs with animations off, so the new screen
    /// appears instantly (no fade).
    ///
    ///     await game.cut { game.startGame() }
    func cut(blankFor seconds: Double = 0.2, _ change: () -> Void) async {
        guard !isBlank else { return } // ignore double taps mid-cut
        isBlank = true
        try? await Task.sleep(for: .seconds(seconds))

        var noAnimation = Transaction()
        noAnimation.disablesAnimations = true
        withTransaction(noAnimation) {
            change()
            isBlank = false
        }
    }

    func startGame() {
        levelProgress = 0
        isGameComplete = false
        screen = .level(Level.allCases[0])
    }

    /// Called by a level when the player beats it.
    func completeLevel() {
        guard case .level(let current) = screen else { return }
        if let next = Level(rawValue: current.rawValue + 1) {
            // Hard cut straight to the next level (no fade).
            var noAnimation = Transaction()
            noAnimation.disablesAnimations = true
            withTransaction(noAnimation) {
                levelProgress = 0
                screen = .level(next)
            }
        } else {
            isGameComplete = true
        }
    }

    func restart() {
        levelProgress = 0
        isGameComplete = false
        screen = .start
    }
}
