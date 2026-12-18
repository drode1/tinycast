import SwiftUI

/// Modifier tests the palette's own chords share, so an extension's richer chord passes through.
enum PaletteChord {
    /// ⌘ and nothing else of ⌘⌃⌥⇧; Caps Lock, Fn and the numeric pad flag never count.
    static func isPlainCommand(_ modifiers: EventModifiers) -> Bool {
        modifiers.intersection([.command, .control, .option, .shift]) == .command
    }
}
