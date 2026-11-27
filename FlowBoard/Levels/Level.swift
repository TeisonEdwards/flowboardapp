import SwiftUI

/// The list of levels, in play order. This works like a route table.
///
/// To add a level:
///   1. Create a new view in this folder (copy SequenceLevelView as a starting point).
///   2. Add a case below, e.g. `case slider`.
///   3. Return your view for it in `view`.
/// The progress graphic and "next level" logic pick it up automatically.
enum Level: Int, CaseIterable {
    case sequence
    // case slider
    // case holdAndRelease

    @MainActor @ViewBuilder
    var view: some View {
        switch self {
        case .sequence:
            SequenceLevelView()
        }
    }
}
