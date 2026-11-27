import SwiftUI

/// The graphic at the top of every level. It moves left to right as `progress`
/// goes from 0 to 1 and bounces every time it moves.
struct ProgressTrack: View {
    /// 0 = start, 1 = end of the game.
    let progress: Double

    private let iconSize: CGFloat = 44

    var body: some View {
        GeometryReader { geo in
            let travel = geo.size.width - iconSize
            let x = travel * min(max(progress, 0), 1)

            ZStack(alignment: .leading) {
                // Track background
                Capsule()
                    .fill(.white.opacity(0.12))
                    .frame(height: 8)

                // Filled part of the track
                Capsule()
                    .fill(Theme.accent)
                    .frame(width: x + iconSize / 2, height: 8)

                // The moving graphic. To use your own art, add it to Assets.xcassets
                // and replace this with: Image("yourImageName").resizable().scaledToFit()
                Image(systemName: "hare.fill")
                    .font(.system(size: 30))
                    .foregroundStyle(.white)
                    .symbolEffect(.bounce, value: progress)
                    .frame(width: iconSize, height: iconSize)
                    .offset(x: x)
            }
            .frame(maxHeight: .infinity)
            .animation(.spring(response: 0.6, dampingFraction: 0.7), value: progress)
        }
        .frame(height: 56)
        .padding(.horizontal, 24)
        .accessibilityElement()
        .accessibilityLabel("Progress")
        .accessibilityValue("\(Int(progress * 100)) percent")
    }
}

#Preview {
    @Previewable @State var progress = 0.3
    VStack(spacing: 40) {
        ProgressTrack(progress: progress)
        Button("Advance") { progress = progress >= 1 ? 0 : progress + 0.25 }
    }
    .padding()
    .background(.black)
}
