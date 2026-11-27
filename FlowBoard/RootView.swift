import SwiftUI

/// The top-level view. It works like a client-side router: it looks at
/// `game.screen` and shows the matching screen, animating between them.
struct RootView: View {
    @Environment(GameState.self) private var game

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()

            if game.screen == .start {
                StartScreen()
                    .transition(.opacity)
            } else {
                // Levels and the finish screen share a layout: the progress graphic
                // stays mounted at the top so it animates smoothly across levels.
                VStack(spacing: 0) {
                    ProgressTrack(progress: game.overallProgress)
                        .padding(.top, 8)

                    pageContent
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.5), value: game.screen)
    }

    @ViewBuilder
    private var pageContent: some View {
        switch game.screen {
        case .level(let level):
            level.view
                // A new `id` tells SwiftUI this is a brand-new page, so the old
                // level's state is thrown away and the transition plays.
                .id(level)
                .transition(.push(from: .trailing))
        case .finished:
            FinishedScreen()
                .transition(.push(from: .trailing))
        case .start:
            EmptyView()
        }
    }
}

#Preview {
    RootView().environment(GameState())
}
