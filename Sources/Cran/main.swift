import AppKit
import CranCore

// Given arguments Cran is a command, and a command must not put an item in the menu bar.
if CommandLine.arguments.count > 1 {
    exit(command(Array(CommandLine.arguments.dropFirst())))
}

let application = NSApplication.shared
// `NSApplication.delegate` is weak, so the delegate is kept alive here.
let delegate = MainActor.assumeIsolated { AppDelegate() }
application.delegate = delegate
// As well as `LSUIElement`, for the executable run straight from a terminal during development.
application.setActivationPolicy(.accessory)
application.run()

/// Exit 1 for a **Refusal**, 2 for being asked the wrong thing.
private func command(_ words: [String]) -> Int32 {
    switch words.first {
    case "compress": return compress(Array(words.dropFirst()))
    case "shortcuts": return shortcuts()
    case "start-at-login": return startAtLogin(Array(words.dropFirst()))
    default:
        report("usage: Cran compress <in.png> <out.png>")
        report("       Cran shortcuts")
        report("       Cran start-at-login [on|off]")
        return 2
    }
}

private func refused(_ refusal: Refusal) -> Int32 {
    report(refusal.reason)
    if let detail = refusal.detail { report(detail) }
    return 1
}

/// The **Compression** a **Capture** goes through, on any PNG.
private func compress(_ words: [String]) -> Int32 {
    guard words.count == 2 else {
        report("usage: Cran compress <in.png> <out.png>")
        return 2
    }
    let input = URL(filePath: words[0])
    let output = URL(filePath: words[1])
    do throws(Refusal) {
        let toolchain = try Toolchain.resolve()
        let started = Date()
        let outcome = try Compressor(toolchain: toolchain).compress(input, to: output)
        let milliseconds = Int(Date().timeIntervalSince(started) * 1000)
        let percent = Saving.percent(before: outcome.before, after: outcome.after)
        print("\(outcome.line), \(percent) % saved in \(milliseconds) ms → \(output.path)")
        return 0
    } catch {
        return refused(error)
    }
}

private func shortcuts() -> Int32 {
    let domain = "com.apple.symbolichotkeys" as CFString
    CFPreferencesAppSynchronize(domain)
    let plist =
        CFPreferencesCopyAppValue("AppleSymbolicHotKeys" as CFString, domain)
        as? [String: Any] ?? [:]
    let held = SystemShortcuts.held(enabled: SystemShortcuts.enabled(from: plist))
    print(held.sentence ?? "⌘⇧3 and ⌘⇧4 are free for Cran.")
    return held.any ? 1 : 0
}

/// Prints the state macOS reports afterwards, never what was asked for; exit 1 when they differ.
private func startAtLogin(_ words: [String]) -> Int32 {
    var wanted: Bool?
    switch words.first {
    case nil: break
    case "on": wanted = true
    case "off": wanted = false
    default:
        report("usage: Cran start-at-login [on|off]")
        return 2
    }
    if let wanted { LoginItem.set(wanted) }
    let state = LoginItem.state
    let note = state.note.map { " (\($0))" } ?? ""
    print("Start at Login: \(state.isOn ? "on" : "off")\(note)")
    return wanted == nil || wanted == state.isOn ? 0 : 1
}
