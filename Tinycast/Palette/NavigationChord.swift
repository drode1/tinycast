import Foundation

/// The arrow a bare ⌃ letter stands for. docs/features/palette.md#emacs-and-vim-navigation-chords
enum NavigationChord: Equatable, Sendable {
    case down, up, right, left

    /// `character` is the chord's letter through the ASCII-capable layout, lowercased.
    /// `editsText` is true in the native editors, where ⌃H and ⌃K keep deleting as the text system does.
    static func resolve(
        character: String?, bindings: NavigationBindings, editsText: Bool = false
    ) -> NavigationChord? {
        switch character {
        case "n": return .down
        case "p": return .up
        case "f": return .right
        case "b": return .left
        default: break
        }
        guard bindings == .vim, !editsText else { return nil }
        switch character {
        case "j": return .down
        case "k": return .up
        case "l": return .right
        case "h": return .left
        default: return nil
        }
    }
}
