import SwiftUI

/// App entry point — the equivalent of `index.html` + `main.js`.
/// It creates the single shared `GameState` and hands it to every view
/// through the SwiftUI "environment" (similar to React Context).
@main
struct FlowBoardApp: App {
    @State private var game = GameState()

    init() {
        // Load all sound files up front so the first tap has no delay.
        SoundPlayer.shared.preload()
        Theme.registerFonts()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(game)
                .preferredColorScheme(.dark)
        }
    }
}
