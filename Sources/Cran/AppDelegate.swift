import AppKit
import CranCore

/// Shortcut → Capture → Compression → Image → clipboard and Thumbnail.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var status: MenuBarStatus!
    private var hotKeys: HotKeys!
    private var thumbnails: Thumbnails!
    private let store = ImageStore.standard
    private var capturing = false
    private var shortcutWatch: Timer?

    private static let launchedBefore = "launchedBefore"

    func applicationDidFinishLaunching(_ notification: Notification) {
        // LaunchServices only refuses a second launch of the same bundle path; a copy elsewhere or
        // the bare executable starts anyway. The identifier is literal: the bare one has none.
        let me = NSRunningApplication.current
        if NSRunningApplication.runningApplications(withBundleIdentifier: "dev.apoena.cran")
            .contains(where: { $0 != me })
        {
            report("Cran is already running.")
            NSApp.terminate(nil)
            return
        }

        status = MenuBarStatus()
        thumbnails = Thumbnails()
        status.imagesFolder = store.folder
        status.onOpen = { [weak self] in self?.checkSystemShortcuts() }

        hotKeys = HotKeys { [weak self] chord in self?.take(chord) }
        do throws(Refusal) {
            try hotKeys.register()
        } catch {
            status.set(error.reason, for: .hotKeys)
        }

        do throws(Refusal) {
            try store.prepare()
            _ = try Toolchain.resolve()
        } catch {
            status.set(error.reason, for: .toolchain)
        }
        store.sweep(now: Date())

        checkSystemShortcuts()
        // Nothing announces the change, so it is read again until both are off.
        shortcutWatch = Timer.scheduledTimer(withTimeInterval: 10, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.checkSystemShortcuts() }
        }

        startAtLoginOnce()
    }

    private func checkSystemShortcuts() {
        let domain = "com.apple.symbolichotkeys" as CFString
        CFPreferencesAppSynchronize(domain)
        let plist =
            CFPreferencesCopyAppValue("AppleSymbolicHotKeys" as CFString, domain)
            as? [String: Any] ?? [:]
        let held = SystemShortcuts.held(enabled: SystemShortcuts.enabled(from: plist))
        status.set(held.sentence, for: .systemShortcuts)
    }

    /// Once, at the first launch from a bundle; the menu owns it afterwards.
    private func startAtLoginOnce() {
        guard Bundle.main.bundleURL.pathExtension == "app",
            !UserDefaults.standard.bool(forKey: Self.launchedBefore)
        else { return }
        UserDefaults.standard.set(true, forKey: Self.launchedBefore)
        LoginItem.set(true)
    }

    private func take(_ chord: HotKeys.Chord) {
        guard !capturing else { return }

        do throws(Refusal) {
            try Capturer.screenRecording()
            status.set(nil, for: .screenRecording)
        } catch {
            status.set(error.reason, for: .screenRecording)
            NSSound.beep()
            return
        }

        capturing = true
        let kind: Capturer.Kind = chord == .area ? .area : .fullscreen
        let display = kind == .fullscreen ? Capturer.displayUnderPointer() : nil
        let store = store

        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let result: Result<Captured?, Refusal>
            do throws(Refusal) {
                result = .success(try Self.capture(kind, display: display, store: store))
            } catch {
                result = .failure(error)
            }
            DispatchQueue.main.async {
                MainActor.assumeIsolated { self?.finish(result) }
            }
        }
    }

    private struct Captured {
        let image: URL
        let outcome: Compression.Outcome
    }

    /// Off the main thread. The **Toolchain** is checked first, so nobody drags out an area only to
    /// be refused, and the uncompressed scratch file is gone whatever happens.
    private nonisolated static func capture(
        _ kind: Capturer.Kind, display: Int?, store: ImageStore
    ) throws(Refusal) -> Captured? {
        let toolchain = try Toolchain.resolve()
        try store.prepare()
        store.sweep(now: Date())

        let scratch = store.scratch()
        defer { try? FileManager.default.removeItem(at: scratch) }
        guard try Capturer.capture(kind, to: scratch, display: display) else { return nil }

        let image = store.newImage(at: Date())
        let outcome = try Compressor(toolchain: toolchain).compress(scratch, to: image)
        return Captured(image: image, outcome: outcome)
    }

    private func finish(_ result: Result<Captured?, Refusal>) {
        capturing = false
        switch result {
        case .success(nil):
            return
        case .success(let captured?):
            status.set(nil, for: .capture)
            status.set(nil, for: .toolchain)
            Clipboard.put(captured.image)
            guard let picture = NSImage(contentsOf: captured.image) else { return }
            thumbnails.show(
                image: captured.image,
                picture: picture,
                saving: Saving.line(before: captured.outcome.before, after: captured.outcome.after),
                on: Capturer.screenUnderPointer()
            )
        case .failure(let refusal):
            status.set(refusal.reason, for: .capture)
            report(refusal.reason)
            if let detail = refusal.detail { report(detail) }
            NSSound.beep()
        }
    }
}
