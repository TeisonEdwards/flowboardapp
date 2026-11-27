import SwiftUI

/// The boot screen. The only thing you can interact with is the "BEGIN SYNCH" bar.
///
/// 1. Press and hold the bar: it fills with blue. Letting go early drains it.
/// 2. When full: the top status bar turns blue and the background music starts
///    (or, if the music is already looping from an earlier run, a click plays).
/// 3. Every 0.5s one logo block turns orange, top to bottom.
/// 4. When the last one is lit, both "RDY" labels turn orange. 1s later the
///    whole screen cuts to plain grey for 0.2s, then cuts straight to level 1.
///
/// Everything is laid out in the 390×844 coordinates of the design file
/// (see `DesignCanvas`), so positions match the background art exactly.
struct StartScreen: View {
    @Environment(GameState.self) private var game

    /// How long (in seconds) the button must be held.
    private let holdDuration: Double = 1.5
    /// Gap between each step of the boot animation.
    private let stepDelay: Double = 0.5
    /// Pause after "RDY" lights up before moving to level 1.
    private let finalDelay: Double = 1.0

    @State private var fill: CGFloat = 0
    @State private var isHolding = false
    @State private var hasBooted = false
    @State private var litLogos = 0
    @State private var isReady = false
    @State private var holdTask: Task<Void, Never>?

    var body: some View {
        DesignCanvas {
            Image("BootBackground")
                .resizable()
                .frame(width: designSize.width, height: designSize.height)
                .accessibilityHidden(true)

            // Status bar at the very top.
            Rectangle()
                .fill(hasBooted ? Theme.secondary : Theme.deactivated)
                .place(x: 82, y: 0, width: 226, height: 43)

            // The three logo blocks.
            ForEach(0..<3, id: \.self) { index in
                LogoBlock()
                    .fill(index < litLogos ? Theme.primary : Theme.deactivated)
                    .place(x: 86, y: 127 + CGFloat(index) * 125, width: 217, height: 97)
            }

            // Button, swapped for the boot log once the hold completes.
            ZStack {
                if hasBooted {
                    BootLog()
                        .transition(.opacity)
                } else {
                    synchButton
                        .transition(.opacity)
                }
            }
            .place(x: 21, y: 554, width: 348, height: 87)

            readyLabel.place(x: 16, y: 666, width: 171, height: 92)
            readyLabel.place(x: 203, y: 666, width: 171, height: 92)
        }
        .animation(.easeInOut(duration: 0.2), value: hasBooted)
        .animation(.easeInOut(duration: 0.2), value: litLogos)
        .animation(.easeInOut(duration: 0.2), value: isReady)
    }

    // MARK: - Pieces

    private var synchButton: some View {
        ZStack(alignment: .leading) {
            Theme.primary
            Theme.secondary
                .frame(width: 348 * fill)
            Text("BEGIN SYNCH")
                .font(Theme.unbounded(30, weight: .medium))
                .foregroundStyle(.black)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .frame(maxWidth: .infinity)
        }
        .contentShape(Rectangle())
        // We only use this gesture to know when the finger goes down and up.
        // Our own timer (in beginHold) decides when the hold is long enough.
        .onLongPressGesture(minimumDuration: 60, perform: {}, onPressingChanged: { pressing in
            if pressing { beginHold() } else { cancelHold() }
        })
        .accessibilityLabel("Begin synch")
        .accessibilityHint("Press and hold to start")
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { boot() }
    }

    private var readyLabel: some View {
        Text("RDY")
            .font(Theme.unbounded(70))
            .foregroundStyle(isReady ? Theme.primary : Theme.deactivated)
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            .padding(.horizontal, 6)
            .accessibilityHidden(true)
    }

    // MARK: - Hold logic

    private func beginHold() {
        guard !hasBooted else { return }
        isHolding = true
        Sound.button1.play()

        withAnimation(.linear(duration: holdDuration)) { fill = 1 }

        // Ramp up the haptics while the bar fills, then boot.
        holdTask = Task {
            let ticks = 12
            for tick in 1...ticks {
                try? await Task.sleep(for: .seconds(holdDuration / Double(ticks)))
                if Task.isCancelled { return }
                // Ramp from a faint tick to a full-strength thump. Squaring the
                // progress keeps the start gentle and saves the strength for the end.
                let progress = Double(tick) / Double(ticks)
                let style: UIImpactFeedbackGenerator.FeedbackStyle =
                    progress < 0.4 ? .light : (progress < 0.75 ? .medium : .heavy)
                Haptics.tap(style, intensity: 0.15 + 0.85 * progress * progress)
            }
            boot()
        }
    }

    private func cancelHold() {
        guard !hasBooted else { return }
        holdTask?.cancel()
        holdTask = nil
        isHolding = false
        withAnimation(.easeOut(duration: 0.3)) { fill = 0 }
    }

    private func boot() {
        guard !hasBooted else { return }
        holdTask?.cancel()
        holdTask = nil
        isHolding = false
        fill = 1
        hasBooted = true
        if SoundPlayer.shared.musicStarted {
            // Coming back around: the loop is already playing, so just layer
            // the click on top of it.
            Sound.bootClick.play()
        } else {
            SoundPlayer.shared.startBackgroundMusic()
        }
        Haptics.tap(.heavy)

        Task {
            for index in 1...3 {
                try? await Task.sleep(for: .seconds(stepDelay))
                litLogos = index
                Haptics.tap(.medium)
            }
            isReady = true
            Haptics.success()

            try? await Task.sleep(for: .seconds(finalDelay))
            await game.cut { game.startGame() }
        }
    }
}

// MARK: - Logo block shape

/// One block of the logo, matching "example logo box.svg" (217×97): a rectangle
/// whose top-left and bottom-right corners are rounded with a 75pt radius.
private struct LogoBlock: Shape {
    func path(in rect: CGRect) -> Path {
        let radius = rect.height * 75 / 97.09
        return UnevenRoundedRectangle(
            topLeadingRadius: radius,
            bottomTrailingRadius: radius,
            style: .circular
        )
        .path(in: rect)
    }
}

// MARK: - Boot log

/// Terminal-style text that types itself out (in uneven bursts) after booting.
private struct BootLog: View {
    private let fullText = """
    BOOT_SEQUENCE_BEGUN

    CONNECTING TO MAINFRAME
    NETWORK PLEASE STANDBY FOR
    LOCAL SYNCH
    """

    @State private var visibleCount = 0

    var body: some View {
        Text(fullText.prefix(visibleCount))
            .font(Theme.mono(12))
            .foregroundStyle(.white)
            .lineSpacing(2)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .padding(.top, 2)
            .accessibilityLabel(fullText)
            .task {
                // Jerky "terminal" typing: text arrives in uneven bursts of
                // 1–6 characters, with mostly short gaps and the occasional stall.
                while visibleCount < fullText.count {
                    visibleCount = min(fullText.count, visibleCount + Int.random(in: 1...6))
                    let stall = Int.random(in: 0..<5) == 0
                    let pause = stall ? Double.random(in: 0.12...0.25) : Double.random(in: 0.01...0.05)
                    try? await Task.sleep(for: .seconds(pause))
                }
            }
    }
}

#Preview {
    ZStack {
        Theme.background.ignoresSafeArea()
        StartScreen()
    }
    .environment(GameState())
}
