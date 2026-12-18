import SwiftUI

/// Everything a level screen shares: background art, the progress HUD, the
/// vertical readout, the "AUTH IN PROGRESS..." status line, and — once the
/// last level is beaten — "AUTHENTICATION COMPLETE" plus a full-screen tap
/// that restarts the game. The level's own controls go in `content`.
struct LevelChrome<Content: View>: View {
    @Environment(GameState.self) private var game

    var background = "LevelOneBackground"
    /// 0…1, drives the HUD ring.
    var progress: Double
    /// The little vertical code line in the top-right corner.
    var readout: String
    /// Where "AUTHENTICATION COMPLETE" goes (design-file points). The text
    /// shrinks to fit, so a short frame gives smaller text.
    var completeTextFrame = CGRect(x: 27, y: 226, width: 336, height: 111)
    @ViewBuilder var content: Content

    var body: some View {
        DesignCanvas {
            Image(background)
                .resizable()
                .frame(width: designSize.width, height: designSize.height)
                .accessibilityHidden(true)

            LevelHUD(progress: progress)
                .place(x: LevelHUD.frame.minX, y: LevelHUD.frame.minY,
                       width: LevelHUD.frame.width, height: LevelHUD.frame.height)

            ReadoutLine(text: readout)

            content

            if game.isGameComplete {
                Text("AUTHENTICATION\nCOMPLETE")
                    .font(Theme.unbounded(30, weight: .medium))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.leading)
                    .lineLimit(2)
                    .minimumScaleFactor(0.4)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .place(x: completeTextFrame.minX, y: completeTextFrame.minY,
                           width: completeTextFrame.width, height: completeTextFrame.height)
            } else {
                // Status line at the bottom (matches where it sat in the art).
                Text("AUTH IN PROGRESS...")
                    .font(Theme.mono(12))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                    .place(x: 0, y: 816.7, width: designSize.width, height: 16)
                    .accessibilityHidden(true)
            }
        }
        // Once the game is complete, a full-screen tap catcher sits on top of
        // everything (so the level's controls no longer respond) and restarts.
        .overlay {
            if game.isGameComplete {
                Color.clear
                    .contentShape(Rectangle())
                    .ignoresSafeArea()
                    .onTapGesture {
                        Sound.button3.play()
                        Haptics.tap(.light)
                        Task { await game.cut { game.restart() } }
                    }
                    .accessibilityElement()
                    .accessibilityLabel("Authentication complete")
                    .accessibilityHint("Tap to return to the start")
                    .accessibilityAddTraits(.isButton)
            }
        }
    }
}

/// A short line of mono text running bottom-to-top in the top-right corner,
/// like a terminal readout. It always starts at the same bottom point.
struct ReadoutLine: View {
    let text: String

    /// Room for about 13 characters (the rotated line runs from y 102 up to y 2).
    private let length: CGFloat = 100

    var body: some View {
        Text(text)
            .font(Theme.mono(12))
            .foregroundStyle(.white)
            .lineLimit(1)
            .fixedSize()
            // Pin the start of the text to the leading edge, then rotate so
            // "leading" becomes the bottom.
            .frame(width: length, height: 14, alignment: .leading)
            .rotationEffect(.degrees(-90))
            .position(x: 362.8, y: 102 - length / 2)
            .accessibilityHidden(true)
    }

    static let initial = "IN+ ---12-1-0"

    /// Something like "QX+ -4-07-31" — a tag, then digits and dashes.
    static func random() -> String {
        let letters = Array("ABCDEFGHIJKLMNOPQRSTUVWXYZ")
        let tag = String((0..<Int.random(in: 2...3)).map { _ in letters.randomElement()! })
        let sign = ["+", "-", ""].randomElement()!
        let body = String((0..<Int.random(in: 6...9)).map { _ in
            Array("0123456789--").randomElement()!
        })
        return "\(tag)\(sign) \(body)"
    }
}
