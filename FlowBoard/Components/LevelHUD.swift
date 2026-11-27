import SwiftUI

/// The progress ring + level crosshair at the top of every level.
///
/// The orange ring rotates around its center as `progress` goes from 0 to 1,
/// making one full turn (360°) when the level is complete. The crosshair sits
/// on top and stays still.
struct LevelHUD: View {
    /// 0 = level just started, 1 = level complete.
    let progress: Double

    var body: some View {
        ZStack {
            Image("ProgressIndicator")
                .resizable()
                .frame(width: 118, height: 118)
                .rotationEffect(.degrees(360 * min(max(progress, 0), 1)))
                .animation(.easeOut(duration: 0.15), value: progress)

            Image("LevelIndicator")
                .resizable()
                .frame(width: 147, height: 147)
        }
        .frame(width: 147, height: 147)
        .accessibilityElement()
        .accessibilityLabel("Level progress")
        .accessibilityValue("\(Int(progress * 100)) percent")
    }
}

extension LevelHUD {
    /// Where the HUD sits in design-file coordinates (centered on the rails in
    /// the level backgrounds). Use with `.place(...)` inside a `DesignCanvas`.
    static let frame = CGRect(x: 121.5, y: 79, width: 147, height: 147)
}

#Preview {
    @Previewable @State var progress = 0.0
    VStack(spacing: 40) {
        LevelHUD(progress: progress)
        Button("Advance") { progress = progress >= 1 ? 0 : progress + 0.2 }
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(Theme.background)
}
