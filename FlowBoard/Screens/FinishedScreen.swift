import SwiftUI

/// Shown after the last level. Placeholder until more levels exist.
struct FinishedScreen: View {
    @Environment(GameState.self) private var game
    @State private var celebrate = false

    var body: some View {
        VStack(spacing: 32) {
            Image(systemName: "star.fill")
                .font(.system(size: 96))
                .foregroundStyle(.yellow)
                .symbolEffect(.bounce, value: celebrate)
                .rotationEffect(.degrees(celebrate ? 360 : 0))
                .animation(.spring(response: 0.8, dampingFraction: 0.6), value: celebrate)

            Text("You did it!")
                .font(.system(size: 40, weight: .black, design: .rounded))

            Button("Play again") {
                Sound.button1.play()
                Haptics.tap()
                game.restart()
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
        }
        .onAppear {
            celebrate = true
            Haptics.success()
        }
    }
}
