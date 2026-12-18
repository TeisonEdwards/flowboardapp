import SwiftUI

/// A grid of buttons that all start inactive.
///
/// - Steps 1…(n-1): a random button lights up the moment the level starts; the
///   player taps it and the next one lights up immediately.
/// - Final step: every button in `finalChord` (the top row by default) lights
///   up together, and the player has to hold fingers on all of them at once.
///
/// Touching an inactive button does nothing.
///
/// Shared chrome (HUD, readout, end-of-game message) comes from `LevelChrome`.
struct TapTargetLevelView: View {
    @Environment(GameState.self) private var game

    // Settings — change these per level in `Level.swift`.
    var background = "LevelOneBackground"
    var buttonCount = 9
    var columns = 3
    /// Total steps, including the final multi-finger step.
    var tapsToPass = 5
    /// Buttons that must be held together on the final step. Empty = the final
    /// step is just another single tap.
    var finalChord: Set<Int> = [0, 1, 2]

    // Grid layout in design-file points (matches level_one_background.svg).
    private let buttonSize = CGSize(width: 96, height: 136)
    private let gridOrigin = CGPoint(x: 27, y: 337)
    private let spacing = CGSize(width: 120, height: 155.5)

    /// Buttons currently lit. One for a normal step, several for the chord.
    @State private var activeButtons: Set<Int> = []
    /// Buttons with a finger on them right now.
    @State private var pressedButtons: Set<Int> = []
    @State private var taps = 0
    @State private var isComplete = false
    /// The little vertical code line in the top-right corner. Changes every hit.
    @State private var readout = ReadoutLine.initial

    /// True while waiting for the multi-finger hold.
    private var isChordStep: Bool { activeButtons.count > 1 }

    var body: some View {
        LevelChrome(background: background,
                    progress: Double(taps) / Double(tapsToPass),
                    readout: readout) {
            ForEach(0..<buttonCount, id: \.self) { index in
                let column = index % columns
                let row = index / columns
                let isActive = activeButtons.contains(index)
                Image(isActive ? "ButtonActive" : "ButtonInactive")
                    .resizable()
                    .contentShape(Rectangle())
                    // A zero-distance drag reports finger down (first onChanged)
                    // and finger up (onEnded). Each button tracks its own finger,
                    // so several buttons can be held at once (multi-touch).
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { _ in fingerDown(on: index) }
                            .onEnded { _ in fingerUp(from: index) }
                    )
                    .place(x: gridOrigin.x + CGFloat(column) * spacing.width,
                           y: gridOrigin.y + CGFloat(row) * spacing.height,
                           width: buttonSize.width, height: buttonSize.height)
                    .accessibilityElement()
                    .accessibilityLabel("Button \(index + 1)")
                    .accessibilityValue(isActive ? "Active" : "Inactive")
                    .accessibilityAddTraits(.isButton)
                    .accessibilityAction {
                        // VoiceOver can't do a 3-finger hold, so activating any
                        // lit button counts as completing the step.
                        if isActive { stepCompleted() }
                    }
            }
        }
        // First button is live as soon as the level appears.
        .onAppear { activateNextStep(after: nil) }
    }

    // MARK: - Game logic

    private func fingerDown(on index: Int) {
        // onChanged fires repeatedly while the finger moves; only act on the first.
        guard !pressedButtons.contains(index) else { return }
        pressedButtons.insert(index)

        // Chord step: complete the moment every lit button has a finger on it.
        if isChordStep, activeButtons.isSubset(of: pressedButtons) {
            stepCompleted()
        }
    }

    private func fingerUp(from index: Int) {
        pressedButtons.remove(index)

        // Normal step: a tap counts when the finger lifts off the lit button.
        if !isChordStep, activeButtons.contains(index) {
            stepCompleted()
        }
    }

    private func stepCompleted() {
        guard !activeButtons.isEmpty, !isComplete else { return }

        Haptics.tap(.light)
        readout = ReadoutLine.random()
        let previous = activeButtons
        activeButtons = []
        taps += 1
        game.levelProgress = Double(taps) / Double(tapsToPass)

        if taps >= tapsToPass {
            isComplete = true
            // The completion chime replaces the normal tap sound on the final step.
            Sound.complete3Tone.play()
            Haptics.success()
            if game.isOnLastLevel {
                // Show the completion message right away.
                game.completeLevel()
            } else {
                // Short pause so the full ring is visible before the next level.
                Task {
                    try? await Task.sleep(for: .seconds(0.8))
                    game.completeLevel()
                }
            }
        } else {
            Sound.button2.play()
            // The next button(s) are live immediately.
            activateNextStep(after: previous)
        }
    }

    /// Lights the chord on the final step, otherwise one random button
    /// (never the same one twice in a row).
    private func activateNextStep(after previous: Set<Int>?) {
        if taps == tapsToPass - 1, !finalChord.isEmpty {
            activeButtons = finalChord
        } else {
            let choices = (0..<buttonCount).filter { !(previous ?? []).contains($0) }
            activeButtons = choices.randomElement().map { [$0] } ?? []
        }
    }
}

#Preview {
    TapTargetLevelView()
        .background(Theme.background)
        .environment(GameState())
}
