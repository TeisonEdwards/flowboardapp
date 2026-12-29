import SwiftUI

/// Level two: two buttons and two sliders, used in a fixed order.
///
/// 1. Only the top-right button is lit (orange). Tap it.
/// 2. Both sliders light up orange. Drag each knob all the way along its track
///    (the left one top → bottom, the bottom one left → right). Letting go
///    early snaps the knob back to the start; a tap does nothing.
/// 3. Once both sliders are done, the bottom-right button lights up blue. Tap it
///    to finish the level.
///
/// Layout numbers come straight from the level two design (390×844 artboard).
struct SliderLevelView: View {
    @Environment(GameState.self) private var game

    @State private var firstPressed = false
    @State private var verticalDone = false
    @State private var horizontalDone = false
    @State private var secondPressed = false
    @State private var readout = ReadoutLine.initial

    private let totalSteps = 4
    private var stepsDone: Int {
        [firstPressed, verticalDone, horizontalDone, secondPressed].filter { $0 }.count
    }
    private var slidersLive: Bool { firstPressed }
    private var secondLive: Bool { verticalDone && horizontalDone && !secondPressed }

    var body: some View {
        LevelChrome(progress: Double(stepsDone) / Double(totalSteps),
                    readout: readout,
                    // The controls start at y 279, so the end message sits in
                    // the gap under the HUD (smaller than on level one).
                    completeTextFrame: CGRect(x: 27, y: 230, width: 336, height: 44)) {

            // Outlines around the two slider tracks.
            RoundedRectangle(cornerRadius: 16)
                .strokeBorder(.white, lineWidth: 1)
                .place(x: 18, y: 279, width: 160, height: 349)
                .accessibilityHidden(true)
            RoundedRectangle(cornerRadius: 16)
                .strokeBorder(.white, lineWidth: 1)
                .place(x: 18, y: 636, width: 354, height: 160)
                .accessibilityHidden(true)

            // Decorative bar between the two buttons.
            Theme.controlOff
                .place(x: 186, y: 444, width: 186, height: 16)
                .accessibilityHidden(true)

            SlideControl(axis: .vertical,
                         track: CGRect(x: 34, y: 295, width: 128, height: 317),
                         knobLength: 64,
                         isEnabled: slidersLive,
                         isDone: $verticalDone,
                         label: "Left slider",
                         onComplete: stepCompleted)

            SlideControl(axis: .horizontal,
                         track: CGRect(x: 34, y: 652, width: 322, height: 128),
                         knobLength: 64,
                         isEnabled: slidersLive,
                         isDone: $horizontalDone,
                         label: "Bottom slider",
                         onComplete: stepCompleted)

            PanelButton(fill: firstPressed ? Theme.controlDone : Theme.primary,
                        isEnabled: !firstPressed,
                        label: "Top button") {
                firstPressed = true
                stepCompleted()
            }
            .place(x: 186, y: 279, width: 186, height: 149)

            PanelButton(fill: secondPressed ? Theme.controlDone
                              : (secondLive ? Theme.secondary : Theme.controlOff),
                        isEnabled: secondLive,
                        firesOnTouchDown: true,
                        label: "Bottom button") {
                secondPressed = true
                stepCompleted()
            }
            .place(x: 186, y: 476, width: 186, height: 152)
        }
        // The final button finishes the level with a success buzz. Warm up the
        // Taptic Engine the moment it lights up so that buzz has no lag.
        .onChange(of: secondLive) { _, live in
            if live { Haptics.prepareNotification() }
        }
    }

    private func stepCompleted() {
        readout = ReadoutLine.random()
        game.levelProgress = Double(stepsDone) / Double(totalSteps)

        guard stepsDone >= totalSteps else {
            Sound.button2.play()
            Haptics.tap(.light)
            return
        }

        Sound.complete3Tone.play()
        Haptics.success()
        if game.isOnLastLevel {
            game.completeLevel()
        } else {
            Task {
                try? await Task.sleep(for: .seconds(0.8))
                game.completeLevel()
            }
        }
    }
}

// MARK: - Pieces

/// A flat rectangular button with a thin white border.
/// Fires when the finger lifts (a normal tap), or the moment a finger lands
/// if `firesOnTouchDown` is true.
private struct PanelButton: View {
    let fill: Color
    let isEnabled: Bool
    var firesOnTouchDown = false
    let label: String
    let action: () -> Void

    var body: some View {
        Rectangle()
            .fill(fill)
            .overlay(Rectangle().strokeBorder(.white, lineWidth: 1))
            .contentShape(Rectangle())
            // A zero-distance drag reports finger down (onChanged) and finger up
            // (onEnded). Once `action` runs the button is disabled, so the
            // repeated onChanged calls while the finger stays down do nothing.
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in
                        if firesOnTouchDown, isEnabled {
                            action()
                        } else if isEnabled {
                            // Finger is down; the buzz on lift will follow shortly.
                            Haptics.prepareNotification()
                        }
                    }
                    .onEnded { _ in if !firesOnTouchDown, isEnabled { action() } }
            )
            .accessibilityElement()
            .accessibilityLabel(label)
            .accessibilityValue(isEnabled ? "Active" : "Inactive")
            .accessibilityAddTraits(.isButton)
    }
}

/// A knob that has to be dragged the full length of its track.
///
/// - Off: grey knob, no trail, ignores touches.
/// - On: orange knob. Behind it a near-white trail fills in from the start of
///   the track as the knob moves.
/// - Reaching the end locks it there and calls `onComplete`. Letting go before
///   the end springs the knob back to the start.
private struct SlideControl: View {
    enum Axis { case horizontal, vertical }

    let axis: Axis
    /// The whole area the knob moves through, in design points.
    let track: CGRect
    /// Knob size along the direction of travel (the other side fills the track).
    let knobLength: CGFloat
    let isEnabled: Bool
    @Binding var isDone: Bool
    let label: String
    let onComplete: () -> Void

    /// 0 = at the start, 1 = at the end.
    @State private var fraction: CGFloat = 0
    /// Where the knob was when the current drag started (nil = finger missed the knob).
    @State private var dragStart: CGFloat?

    /// How close to the end counts as "all the way" (so it doesn't need pixel precision).
    private let finishThreshold: CGFloat = 0.97
    /// Extra grab area around the knob, in points.
    private let grabSlop: CGFloat = 16

    private var trackLength: CGFloat { axis == .vertical ? track.height : track.width }
    private var travel: CGFloat { trackLength - knobLength }
    private var knobOffset: CGFloat { fraction * travel }

    var body: some View {
        ZStack(alignment: .topLeading) {
            // Trail: from the start of the track to the far edge of the knob.
            if isEnabled {
                Theme.controlDone
                    .frame(width: axis == .horizontal ? knobOffset + knobLength : track.width,
                           height: axis == .vertical ? knobOffset + knobLength : track.height)
            }

            (isEnabled ? Theme.primary : Theme.controlOff)
                .frame(width: axis == .horizontal ? knobLength : track.width,
                       height: axis == .vertical ? knobLength : track.height)
                .offset(x: axis == .horizontal ? knobOffset : 0,
                        y: axis == .vertical ? knobOffset : 0)
        }
        .frame(width: track.width, height: track.height, alignment: .topLeading)
        .contentShape(Rectangle())
        // The gesture lives on the (still) track, not the moving knob, so the
        // drag positions stay steady while the knob slides.
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged(dragChanged)
                .onEnded { _ in dragEnded() }
        )
        .place(x: track.minX, y: track.minY, width: track.width, height: track.height)
        .accessibilityElement()
        .accessibilityLabel(label)
        .accessibilityValue(isDone ? "Complete" : (isEnabled ? "Active" : "Inactive"))
        .accessibilityHint(isEnabled && !isDone ? "Drag all the way across" : "")
        .accessibilityAction { if isEnabled && !isDone { finish() } }
    }

    private func dragChanged(_ value: DragGesture.Value) {
        guard isEnabled, !isDone else { return }

        if dragStart == nil {
            // Only start if the finger came down on (or right next to) the knob.
            let start = axis == .vertical ? value.startLocation.y : value.startLocation.x
            guard start >= knobOffset - grabSlop,
                  start <= knobOffset + knobLength + grabSlop else { return }
            dragStart = fraction
        }
        guard let dragStart else { return }

        let moved = axis == .vertical ? value.translation.height : value.translation.width
        fraction = min(max(dragStart + moved / travel, 0), 1)

        if fraction >= finishThreshold { finish() }
    }

    private func dragEnded() {
        dragStart = nil
        guard !isDone else { return }
        withAnimation(.spring(duration: 0.3)) { fraction = 0 }
    }

    private func finish() {
        dragStart = nil
        withAnimation(.easeOut(duration: 0.08)) { fraction = 1 }
        isDone = true
        onComplete()
    }
}

#Preview {
    SliderLevelView()
        .background(Theme.background)
        .environment(GameState())
}
