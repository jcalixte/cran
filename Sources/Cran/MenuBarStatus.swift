import AppKit

/// The menu-bar item. When something is wrong the symbol changes, not only its tint: a tint is
/// invisible at menu-bar size.
@MainActor
final class MenuBarStatus: NSObject, NSMenuDelegate {
    /// Kept apart because they fail independently and at the same moment.
    enum Concern: CaseIterable {
        case hotKeys
        case systemShortcuts
        case screenRecording
        case toolchain
        /// The last **Capture** was **Refused**. Cleared by the next one that works.
        case capture

        /// Where in System Settings the fix is, when it is there.
        var settings: (title: String, url: String)? {
            switch self {
            case .systemShortcuts:
                (
                    "Open Keyboard Shortcuts…",
                    "x-apple.systempreferences:com.apple.Keyboard-Settings.extension"
                )
            case .screenRecording:
                (
                    "Open Screen Recording Settings…",
                    "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture"
                )
            default: nil
            }
        }
    }

    var onOpen: (() -> Void)?
    var imagesFolder: URL?

    private let item: NSStatusItem
    private var problems: [Concern: String] = [:]
    private let menu = NSMenu()

    override init() {
        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        super.init()
        menu.delegate = self
        item.menu = menu
        apply()
    }

    func set(_ reason: String?, for concern: Concern) {
        problems[concern] = reason
        apply()
    }

    private var current: [(Concern, String)] {
        Concern.allCases.compactMap { concern in problems[concern].map { (concern, $0) } }
    }

    private func apply() {
        let reasons = current.map(\.1)
        let description = reasons.isEmpty ? "Cran" : "Cran — " + reasons.joined(separator: " ")
        let image = NSImage(
            systemSymbolName: reasons.isEmpty
                ? "camera.viewfinder" : "exclamationmark.triangle.fill",
            accessibilityDescription: description
        )
        image?.isTemplate = true
        item.button?.image = image
        item.button?.toolTip = description
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        onOpen?()
        fill()
    }

    private func fill() {
        menu.removeAllItems()
        for (concern, reason) in current {
            let header = NSMenuItem(title: reason, action: nil, keyEquivalent: "")
            header.isEnabled = false
            menu.addItem(header)
            if let settings = concern.settings {
                let open = NSMenuItem(
                    title: settings.title, action: #selector(openSettings(_:)), keyEquivalent: "")
                open.target = self
                open.representedObject = settings.url
                menu.addItem(open)
            }
        }
        if !current.isEmpty { menu.addItem(.separator()) }

        let folder = NSMenuItem(
            title: "Open Images Folder", action: #selector(openImages), keyEquivalent: "")
        folder.target = self
        menu.addItem(folder)

        let login = LoginItem.state
        let toggle = NSMenuItem(
            title: login.menuTitle, action: #selector(toggleLoginItem), keyEquivalent: "")
        toggle.target = self
        toggle.state = login.isOn ? .on : .off
        menu.addItem(toggle)

        menu.addItem(.separator())
        menu.addItem(
            withTitle: "Quit Cran",
            action: #selector(NSApplication.terminate(_:)),
            keyEquivalent: "q"
        )
    }

    @objc private func openSettings(_ sender: NSMenuItem) {
        guard let string = sender.representedObject as? String, let url = URL(string: string) else {
            return
        }
        NSWorkspace.shared.open(url)
    }

    @objc private func openImages() {
        guard let imagesFolder else { return }
        NSWorkspace.shared.open(imagesFolder)
    }

    @objc private func toggleLoginItem() {
        LoginItem.flip()
    }
}
