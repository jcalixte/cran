import AppKit
import CranCore

/// The **Capture** itself is macOS's `screencapture` (ADR 0001): its selection UI, its Space for a
/// **Window Capture**, its Escape.
enum Capturer {
    enum Kind {
        case area
        case fullscreen
    }

    private static let screencapture = URL(filePath: "/usr/sbin/screencapture")

    /// False when the person pressed Escape, which leaves no file behind.
    static func capture(_ kind: Kind, to file: URL, display: Int?) throws(Refusal) -> Bool {
        var arguments = ["-x"]
        switch kind {
        case .area: arguments.append("-i")
        case .fullscreen: if let display { arguments += ["-D", "\(display)"] }
        }
        arguments.append(file.path)

        let exit = try Shell.run(screencapture, arguments)
        if FileManager.default.fileExists(atPath: file.path) { return true }
        if kind == .area { return false }
        throw Refusal("screencapture wrote nothing (exit \(exit.status)).", detail: exit.stderr)
    }

    /// `screencapture -D` counts displays from 1 in the order CoreGraphics lists them, main first.
    @MainActor
    static func displayUnderPointer() -> Int? {
        guard let id = screenUnderPointer()?.displayID else { return nil }
        var count: UInt32 = 0
        CGGetActiveDisplayList(0, nil, &count)
        var displays = [CGDirectDisplayID](repeating: 0, count: Int(count))
        CGGetActiveDisplayList(count, &displays, &count)
        return displays.firstIndex(of: id).map { $0 + 1 }
    }

    @MainActor
    static func screenUnderPointer() -> NSScreen? {
        let pointer = NSEvent.mouseLocation
        return NSScreen.screens.first { NSMouseInRect(pointer, $0.frame, false) } ?? NSScreen.main
    }

    /// Asked of Cran, the responsible process, even though `screencapture` does the capturing.
    /// The first refusal also shows macOS's prompt.
    @MainActor
    static func screenRecording() throws(Refusal) {
        guard !CGPreflightScreenCaptureAccess() else { return }
        CGRequestScreenCaptureAccess()
        throw Refusal(
            "Cran needs Screen Recording: Privacy & Security → Screen & System Audio Recording, "
                + "then quit and reopen Cran.")
    }
}

extension NSScreen {
    var displayID: CGDirectDisplayID? {
        deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? CGDirectDisplayID
    }
}
