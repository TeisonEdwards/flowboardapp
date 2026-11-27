import SwiftUI
import CoreText

/// Shared colors and fonts, like CSS custom properties (`--primary`, `--background`).
enum Theme {
    // MARK: - Brand colors

    /// Orange. Used for "on" / ready states.
    static let primary = Color(hex: 0xE84D23)
    /// Blue. Used for progress and active highlights.
    static let secondary = Color(hex: 0x16BFEE)
    /// Dark grey app background.
    static let background = Color(hex: 0x383838)
    /// Mid grey for anything inactive / not lit yet.
    static let deactivated = Color(hex: 0x606060)

    static let accent = LinearGradient(
        colors: [secondary, primary],
        startPoint: .leading,
        endPoint: .trailing
    )

    /// One color per pad in the sequence level.
    static let padColors: [Color] = [
        .red, .orange, .yellow,
        .green, .mint, .cyan,
        .blue, .purple, .pink,
    ]

    // MARK: - Fonts

    /// The wide display font used for buttons and big labels.
    static func unbounded(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .custom("Unbounded", size: size).weight(weight)
    }

    /// The terminal-style mono font used for small readouts.
    static func mono(_ size: CGFloat) -> Font {
        .custom("IBM Plex Mono", size: size)
    }

    /// Makes the bundled .ttf files in `Resources/Fonts` usable by name.
    /// Call once at launch. (Doing it in code means no Info.plist edits.)
    static func registerFonts() {
        let urls = Bundle.main.urls(forResourcesWithExtension: "ttf", subdirectory: nil) ?? []
        for url in urls {
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
    }
}

extension Color {
    /// `Color(hex: 0xE84D23)` — same as `#E84D23` in CSS.
    init(hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}
