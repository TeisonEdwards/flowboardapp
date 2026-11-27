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
/// If this is the last level, "AUTHENTICATION COMPLETE" appears between the HUD
/// and the buttons, and any tap on the screen returns to the boot screen.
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
    @State private var readout = "IN+ ---12-1-0"

    /// True while waiting for the multi-finger hold.
    private var isChordStep: Bool { activeButtons.count > 1 }

    var body: some View {
        DesignCanvas {
            Image(background)
                .resizable()
                .frame(width: designSize.width, height: designSize.height)
                .accessibilityHidden(true)

            LevelHUD(progress: Double(taps) / Double(tapsToPass))
                .place(x: LevelHUD.frame.minX, y: LevelHUD.frame.minY,
                       width: LevelHUD.frame.width, height: LevelHUD.frame.height)

            ReadoutLine(text: readout)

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

            // Status line at the bottom (matches where it sat in the art).
            // Hidden once authentication is complete.
            if !game.isGameComplete {
                Text("AUTH IN PROGRESS...")
                    .font(Theme.mono(12))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                    .place(x: 0, y: 816.7, width: designSize.width, height: 16)
                    .accessibilityHidden(true)
            }

            if game.isGameComplete {
                Text("AUTHENTICATION\nCOMPLETE")
                    .font(Theme.unbounded(30, weight: .medium))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.leading)
                    .lineLimit(2)
                    .minimumScaleFactor(0.5)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .place(x: 27, y: 226, width: 336, height: 111)
            }
        }
        // Once the game is complete, a full-screen tap catcher sits on top of
        // everything (so the grid buttons no longer respond) and restarts.
        .overlay {
            if game.isGameComplete {
                Color.clear
                    .contentShape(Rectangle())
                    .ignoresSafeArea()
                    .onTapGesture {
                        Haptics.tap(.light)
                        Task { await game.cut { game.restart() } }
                    }
                    .accessibilityElement()
                    .accessibilityLabel("Authentication complete")
                    .accessibilityHint("Tap to return to the start")
                    .accessibilityAddTraits(.isButton)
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

        Sound.button2.play()
        Haptics.tap(.light)
        readout = ReadoutLine.random()
        let previous = activeButtons
        activeButtons = []
        taps += 1
        game.levelProgress = Double(taps) / Double(tapsToPass)

        if taps >= tapsToPass {
            isComplete = true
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

/// A short line of mono text running bottom-to-top in the top-right corner,
/// like a terminal readout. It always starts at the same bottom point.
private struct ReadoutLine: View {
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

#Preview {
    TapTargetLevelView()
        .background(Theme.background)
        .environment(GameState())
}
