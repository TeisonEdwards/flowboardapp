import SwiftUI

/// The look of a single glowing pad. A `ButtonStyle` is like a CSS class for
/// buttons, and it gets the pressed state for free (like `:active`).
struct PadButtonStyle: ButtonStyle {
    let color: Color
    /// Lit up by the game (e.g. while showing the sequence).
    let isLit: Bool

    func makeBody(configuration: Configuration) -> some View {
        let glowing = isLit || configuration.isPressed

        RoundedRectangle(cornerRadius: 22, style: .continuous)
            .fill(color.opacity(glowing ? 1 : 0.28))
            .overlay(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .strokeBorder(color.opacity(0.9), lineWidth: 2)
            )
            .aspectRatio(1, contentMode: .fit)
            .shadow(color: color.opacity(glowing ? 0.9 : 0), radius: glowing ? 18 : 0)
            .scaleEffect(configuration.isPressed ? 0.9 : (isLit ? 1.08 : 1))
            .animation(.spring(response: 0.25, dampingFraction: 0.55), value: glowing)
            .animation(.spring(response: 0.25, dampingFraction: 0.55), value: configuration.isPressed)
    }
}
