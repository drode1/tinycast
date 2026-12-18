import Foundation

/// Which ⌃ letter chords step through the palette's lists, on top of the arrow keys.
enum NavigationBindings: String, CaseIterable, Identifiable, Sendable {
    /// ⌃N/⌃P/⌃F/⌃B, the macOS text-system defaults.
    case emacs
    /// ⌃J/⌃K/⌃H/⌃L as well, the way Vim users expect a picker to move. The Emacs chords stay.
    case vim

    var id: String { rawValue }

    var title: String {
        switch self {
        case .emacs: return String(localized: "Emacs (⌃N ⌃P ⌃F ⌃B)")
        case .vim: return String(localized: "Vim (⌃J ⌃K ⌃H ⌃L)")
        }
    }
}
