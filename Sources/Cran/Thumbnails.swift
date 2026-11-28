import AppKit
import CranCore

/// The **Thumbnails** on screen, stacked upwards from the bottom-left of the screen of the latest
/// **Capture**.
@MainActor
final class Thumbnails {
    private static let margin: CGFloat = 16
    private static let spacing: CGFloat = 10

    private var stack = ThumbnailStack<ObjectIdentifier>()
    private var panels: [ObjectIdentifier: ThumbnailPanel] = [:]
    private var screen: NSScreen?

    func show(image: URL, picture: NSImage, saving: String, on screen: NSScreen?) {
        let panel = ThumbnailPanel(image: image, picture: picture, saving: saving)
        panel.onDismiss = { [weak self] panel in self?.remove(panel) }
        let id = ObjectIdentifier(panel)
        panels[id] = panel
        for evicted in stack.push(id) {
            panels.removeValue(forKey: evicted)?.retire()
        }
        self.screen = screen ?? NSScreen.main
        layout()
        panel.orderFrontRegardless()
        panel.startCountdown()
    }

    private func remove(_ panel: ThumbnailPanel) {
        let id = ObjectIdentifier(panel)
        stack.remove(id)
        panels.removeValue(forKey: id)?.retire()
        layout()
    }

    private func layout() {
        guard let visible = screen?.visibleFrame else { return }
        var y = visible.minY + Self.margin
        for id in stack.newestFirst {
            guard let panel = panels[id] else { continue }
            panel.setFrameOrigin(NSPoint(x: visible.minX + Self.margin, y: y))
            y += panel.frame.height + Self.spacing
        }
    }
}
