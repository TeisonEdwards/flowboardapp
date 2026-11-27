import SwiftUI

/// Size of the design file's artboard, in points.
let designSize = CGSize(width: 390, height: 844)

/// Lays out content in the fixed 390×844 coordinate space of the design file and
/// scales it to fit the screen (like an SVG `viewBox`). Children position
/// themselves with `.place(x:y:width:height:)` using the same numbers as Figma.
struct DesignCanvas<Content: View>: View {

    @ViewBuilder var content: Content

    var body: some View {
        GeometryReader { geo in
            let scale = min(geo.size.width / designSize.width, geo.size.height / designSize.height)
            ZStack(alignment: .topLeading) {
                content
            }
            .frame(width: designSize.width, height: designSize.height, alignment: .topLeading)
            .scaleEffect(scale)
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .ignoresSafeArea()
    }
}

extension View {
    /// Position by top-left corner and size, in design-file points.
    func place(x: CGFloat, y: CGFloat, width: CGFloat, height: CGFloat) -> some View {
        frame(width: width, height: height)
            .position(x: x + width / 2, y: y + height / 2)
    }
}
