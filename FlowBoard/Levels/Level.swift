import SwiftUI

/// The list of levels, in play order. This works like a route table.
///
/// To add a level:
///   1. Add a case below, e.g. `case two`.
///   2. Return a view for it in `view` — either `TapTargetLevelView` with
///      different settings, or a brand-new view in this folder.
/// The "next level" logic picks it up automatically.
enum Level: Int, CaseIterable {
    case one
    case two

    @MainActor @ViewBuilder
    var view: some View {
        switch self {
        case .one:
            TapTargetLevelView(background: "LevelOneBackground",
                               buttonCount: 9,
                               columns: 3,
                               tapsToPass: 5,
                               finalChord: [0, 1, 2])
        case .two:
            SliderLevelView()
        }
    }
}
