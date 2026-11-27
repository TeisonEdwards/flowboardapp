import SwiftUI

/// Level 1: some pads light up one at a time in a random order.
/// The player taps them back in the same order.
/// - Correct tap: click sound + light haptic, and the progress graphic moves.
/// - Wrong tap: "denied" sound, error haptic, the grid shakes, and the sequence replays.
struct SequenceLevelView: View {
    @Environment(GameState.self) private var game

    // Settings for this level
    private let columns = 3
    private let padCount = 9
    private let sequenceLength = 4

    // Level state. `@State` is like `useState` in React: changing it redraws the view.
    @State private var sequence: [Int] = []
    @State private var nextStep = 0
    @State private var litPad: Int?
    @State private var acceptingInput = false
    @State private var attempt = 0
    @State private var shakeCount: CGFloat = 0

    var body: some View {
        VStack(spacing: 32) {
            Text(acceptingInput ? "Your turn!" : "Watch…")
                .font(.system(size: 32, weight: .bold, design: .rounded))
                .contentTransition(.numericText())
                .animation(.default, value: acceptingInput)

            LazyVGrid(
                columns: Array(repeating: GridItem(.flexible(), spacing: 16), count: columns),
                spacing: 16
            ) {
                ForEach(0..<padCount, id: \.self) { pad in
                    Button {
                        padTapped(pad)
                    } label: {
                        EmptyView()
                    }
                    .buttonStyle(PadButtonStyle(color: Theme.padColors[pad % Theme.padColors.count],
                                                isLit: litPad == pad))
                    .accessibilityLabel("Pad \(pad + 1)")
                }
            }
            .modifier(ShakeEffect(shakes: shakeCount))
            .padding(.horizontal, 28)

            Text("\(nextStep) / \(sequenceLength)")
                .font(.headline.monospacedDigit())
                .foregroundStyle(.secondary)
        }
        .onAppear {
            sequence = Self.makeSequence(length: sequenceLength, padCount: padCount)
        }
        // Runs when the view appears and again whenever `attempt` changes, and is
        // cancelled automatically if the view goes away (like useEffect with deps).
        .task(id: attempt) {
            await playSequence()
        }
    }

    // MARK: - Game logic

    /// Random pads with no pad repeated back-to-back.
    private static func makeSequence(length: Int, padCount: Int) -> [Int] {
        var result: [Int] = []
        while result.count < length {
            let pad = Int.random(in: 0..<padCount)
            if pad != result.last { result.append(pad) }
        }
        return result
    }

    /// Light up each pad in the sequence, then let the player try.
    private func playSequence() async {
        acceptingInput = false
        nextStep = 0
        game.levelProgress = 0

        do {
            try await Task.sleep(for: .seconds(0.9))
            for pad in sequence {
                litPad = pad
                Sound.button1.play()
                Haptics.tap(.light)
                try await Task.sleep(for: .seconds(0.45))
                litPad = nil
                try await Task.sleep(for: .seconds(0.2))
            }
            acceptingInput = true
        } catch {
            // The task was cancelled (the player left the level). Nothing to do.
        }
    }

    private func padTapped(_ pad: Int) {
        guard acceptingInput else { return }

        if pad == sequence[nextStep] {
            Sound.button2.play()
            Haptics.tap(.medium)
            nextStep += 1
            game.levelProgress = Double(nextStep) / Double(sequence.count)

            if nextStep == sequence.count {
                levelComplete()
            }
        } else {
            acceptingInput = false
            Sound.denied.play()
            Haptics.error()
            withAnimation(.linear(duration: 0.4)) { shakeCount += 1 }
            attempt += 1 // restarts the `.task(id: attempt)` above, replaying the sequence
        }
    }

    private func levelComplete() {
        acceptingInput = false
        Haptics.success()
        Task {
            try? await Task.sleep(for: .seconds(0.8))
            game.completeLevel()
        }
    }
}

#Preview {
    ZStack {
        Theme.background.ignoresSafeArea()
        SequenceLevelView()
    }
    .environment(GameState())
}
