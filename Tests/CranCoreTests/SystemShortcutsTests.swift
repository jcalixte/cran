import Testing

@testable import CranCore

struct SystemShortcutsTests {
    @Test("an entry never written is macOS's default, which is on")
    func missingIsHeld() {
        #expect(SystemShortcuts.held(enabled: [:]) == .init(fullscreen: true, area: true))
    }

    @Test("both off frees both chords, and there is nothing to say")
    func bothOff() {
        let held = SystemShortcuts.held(enabled: [28: false, 30: false])
        #expect(!held.any)
        #expect(held.sentence == nil)
    }

    @Test("the clipboard variants do not count")
    func clipboardVariants() {
        let held = SystemShortcuts.held(enabled: [28: false, 29: true, 30: false, 31: true])
        #expect(!held.any)
    }

    @Test("the sentence names only the chords still held")
    func sentence() {
        let held = SystemShortcuts.held(enabled: [28: false, 30: true])
        #expect(held.sentence?.contains("⌘⇧4") == true)
        #expect(held.sentence?.contains("⌘⇧3") == false)
    }

    @Test("enabled is read whether the preferences store it as a boolean or a number")
    func parse() {
        let plist: [String: Any] = [
            "28": ["enabled": false],
            "30": ["enabled": 1],
            "not-a-number": ["enabled": true],
            "64": "not a dictionary",
        ]
        #expect(SystemShortcuts.enabled(from: plist) == [28: false, 30: true])
    }
}
