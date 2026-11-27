import SwiftUI

/// Shakes a view side to side. Increase `shakes` by 1 inside `withAnimation`
/// to play one shake:
///
///     withAnimation(.linear(duration: 0.4)) { shakeCount += 1 }
///     ...
///     .modifier(ShakeEffect(shakes: shakeCount))
struct ShakeEffect: GeometryEffect {
    var shakes: CGFloat
    var distance: CGFloat = 12

    var animatableData: CGFloat {
        get { shakes }
        set { shakes = newValue }
    }

    func effectValue(size: CGSize) -> ProjectionTransform {
        // Two full wiggles per shake, ending back at the center.
        let x = distance * sin(shakes * .pi * 4)
        return ProjectionTransform(CGAffineTransform(translationX: x, y: 0))
    }
}
