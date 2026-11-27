import SwiftUI

/// The top-level view. It works like a client-side router: it looks at
/// `game.screen` and shows the matching screen, animating between them.
/// Each screen draws its own full-screen layout (background art, HUD, etc).
struct RootView: View {
    @Environment(GameState.self) private var game

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()

            switch game.screen {
            case .start:
                StartScreen()
                    .transition(.opacity)
            case .level(let level):
                level.view
                    // A new `id` tells SwiftUI this is a brand-new page, so the old
                    // level's state is thrown away and the transition plays.
                    .id(level)
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.5), value: game.screen)
        // Plain grey cover used by `game.cut` for hard cuts between screens.
        .overlay {
            if game.isBlank {
                Theme.background.ignoresSafeArea()
            }
        }
        // The design art has its own readouts where the clock would be.
        .statusBarHidden(true)
    }
}

#Preview {
    RootView().environment(GameState())
}
