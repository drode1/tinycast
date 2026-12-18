import SwiftUI
import Testing

@testable import Tinycast

struct NavigationChordTests {
    @Test(arguments: [
        ("n", NavigationChord.down), ("p", .up), ("f", .right), ("b", .left)
    ])
    func emacsChordsWorkUnderEveryBinding(_ character: String, _ expected: NavigationChord) {
        for bindings in NavigationBindings.allCases {
            #expect(NavigationChord.resolve(character: character, bindings: bindings) == expected)
            #expect(
                NavigationChord.resolve(character: character, bindings: bindings, editsText: true)
                    == expected)
        }
    }

    @Test(arguments: [
        ("j", NavigationChord.down), ("k", .up), ("l", .right), ("h", .left)
    ])
    func vimChordsMoveOnlyWithVimBindings(_ character: String, _ expected: NavigationChord) {
        #expect(NavigationChord.resolve(character: character, bindings: .vim) == expected)
        #expect(NavigationChord.resolve(character: character, bindings: .emacs) == nil)
    }

    @Test(arguments: ["j", "k", "l", "h"])
    func nativeEditorsKeepTheTextSystemsVimLetters(_ character: String) {
        #expect(NavigationChord.resolve(character: character, bindings: .vim, editsText: true) == nil)
    }

    @Test(arguments: [nil, "", "x", "a", "J"])
    func otherLettersAreNotNavigation(_ character: String?) {
        for bindings in NavigationBindings.allCases {
            #expect(NavigationChord.resolve(character: character, bindings: bindings) == nil)
        }
    }

    @Test(arguments: [
        (EventModifiers.command, true),
        (EventModifiers([.command, .capsLock]), true),
        (EventModifiers([.command, .numericPad]), true),
        (EventModifiers([.command, .option]), false),
        (EventModifiers([.command, .shift]), false),
        (EventModifiers([.command, .control]), false),
        (EventModifiers.option, false),
        (EventModifiers(), false)
    ] as [(EventModifiers, Bool)])
    func onlyAPlainCommandIsThePalettesOwnChord(_ modifiers: EventModifiers, _ expected: Bool) {
        #expect(PaletteChord.isPlainCommand(modifiers) == expected)
    }
}
