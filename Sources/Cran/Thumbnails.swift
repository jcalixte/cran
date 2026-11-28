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

    func show(image: URL, picture: NSImage, before: Int, after: Int, on screen: NSScreen?) {
        let panel = ThumbnailPanel(image: image, picture: picture, before: before, after: after)
        panel.onDismiss = { [weak self] panel in self?.remove(panel) }
        let id = ObjectIdentifier(panel)
        panels[id] = panel
        for evicted in stack.push(id) {
            panels.removeValue(forKey: evicted)?.retire()
        }
        self.screen = screen ?? NSScreen.main
        layout(entering: panel)
        panel.startCountdown()
    }

    private func remove(_ panel: ThumbnailPanel) {
        let id = ObjectIdentifier(panel)
        stack.remove(id)
        panels.removeValue(forKey: id)?.retire()
        layout()
    }

    /// The newcomer rises into the bottom slot and fades in; the others slide to their new slots
    /// at the same time, so the person sees where each one went. With Reduce Motion, nothing
    /// travels: the newcomer only fades in and the others jump.
    private func layout(entering: ThumbnailPanel? = nil) {
        guard let visible = screen?.visibleFrame else { return }
        let reduced = Motion.reduced
        var slots: [(ThumbnailPanel, NSPoint)] = []
        var y = visible.minY + Self.margin
        for id in stack.newestFirst {
            guard let panel = panels[id] else { continue }
            slots.append((panel, NSPoint(x: visible.minX + Self.margin, y: y)))
            y += panel.frame.height + Self.spacing
        }

        if let entering, let slot = slots.first(where: { $0.0 === entering })?.1 {
            entering.setFrameOrigin(reduced ? slot : NSPoint(x: slot.x, y: slot.y - Motion.rise))
            entering.alphaValue = 0
            entering.orderFrontRegardless()
            Motion.run(Motion.base, Motion.easeOut) {
                entering.animator().alphaValue = 1
                if !reduced {
                    entering.animator().setFrame(entering.frame(at: slot), display: true)
                }
            }
        }

        let moving = slots.filter { $0.0 !== entering && $0.0.frame.origin != $0.1 }
        guard !moving.isEmpty else { return }
        if reduced {
            for (panel, slot) in moving { panel.setFrameOrigin(slot) }
            return
        }
        Motion.run(Motion.base, Motion.easeInOut) {
            for (panel, slot) in moving {
                panel.animator().setFrame(panel.frame(at: slot), display: true)
            }
        }
    }
}

extension NSWindow {
    fileprivate func frame(at origin: NSPoint) -> NSRect {
        NSRect(origin: origin, size: frame.size)
    }
}
