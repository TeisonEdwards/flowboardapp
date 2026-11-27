import Observation

/// Which "page" is on screen. Think of it as the current URL route.
enum Screen: Equatable {
    case start
    case level(Level)
    case finished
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

    /// Progress through the whole game, 0 to 1. Drives the graphic at the top.
    var overallProgress: Double {
        switch screen {
        case .start: return 0
        case .finished: return 1
        case .level(let level):
            return (Double(level.rawValue) + levelProgress) / Double(Level.allCases.count)
        }
    }

    // MARK: - Navigation

    func startGame() {
        levelProgress = 0
        screen = .level(Level.allCases[0])
    }

    /// Called by a level when the player beats it.
    func completeLevel() {
        guard case .level(let current) = screen else { return }
        levelProgress = 0
        if let next = Level(rawValue: current.rawValue + 1) {
            screen = .level(next)
        } else {
            screen = .finished
        }
    }

    func restart() {
        levelProgress = 0
        screen = .start
    }
}
