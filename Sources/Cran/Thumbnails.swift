import AppKit
import CranCore

/// The **Thumbnails** on screen, stacked upwards from the bottom-left of the screen the pointer is
/// on. They appear on the screen of the latest **Capture** and follow the pointer to another one.
@MainActor
final class Thumbnails {
    private static let margin: CGFloat = 16
    private static let spacing: CGFloat = 10
    /// How long the pointer stays on another screen before the stack follows, so a pointer that
    /// only grazes the edge of a display leaves the stack where it is.
    private static let followDelay: TimeInterval = 0.25

    private var stack = ThumbnailStack<ObjectIdentifier>()
    private var panels: [ObjectIdentifier: ThumbnailPanel] = [:]
    private var screen: NSScreen?
    private var pointerWatch: Any?
    private var follow: Timer?

    func show(image: URL, picture: NSImage, before: Int, after: Int, on screen: NSScreen?) {
        let panel = ThumbnailPanel(image: image, picture: picture, before: before, after: after)
        panel.onDismiss = { [weak self] panel in self?.remove(panel) }
        let id = ObjectIdentifier(panel)
        panels[id] = panel
        for evicted in stack.push(id) {
            panels.removeValue(forKey: evicted)?.retire()
        }
        cancelFollow()
        self.screen = screen ?? NSScreen.main
        layout(arriving: [panel])
        panel.startCountdown()
        watchPointer()
    }

    private func remove(_ panel: ThumbnailPanel) {
        let id = ObjectIdentifier(panel)
        stack.remove(id)
        panels.removeValue(forKey: id)?.retire()
        if stack.newestFirst.isEmpty {
            stopWatchingPointer()
        } else {
            layout()
        }
    }

    /// Mouse moves only, never drags: a **Thumbnail** being dragged to another screen stays put
    /// under it. A global monitor of mouse events needs no Accessibility grant.
    private func watchPointer() {
        guard pointerWatch == nil else { return }
        pointerWatch = NSEvent.addGlobalMonitorForEvents(matching: .mouseMoved) { [weak self] _ in
            MainActor.assumeIsolated { self?.pointerMoved() }
        }
    }

    private func stopWatchingPointer() {
        if let pointerWatch { NSEvent.removeMonitor(pointerWatch) }
        pointerWatch = nil
        cancelFollow()
    }

    private func pointerMoved() {
        guard Capturer.screenUnderPointer()?.displayID != screen?.displayID else {
            cancelFollow()
            return
        }
        guard follow == nil else { return }
        follow = Timer.scheduledTimer(withTimeInterval: Self.followDelay, repeats: false) {
            [weak self] _ in
            MainActor.assumeIsolated { self?.followPointer() }
        }
    }

    private func cancelFollow() {
        follow?.invalidate()
        follow = nil
    }

    /// The stack leaves the old screen at once and rises in on the new one, as a newcomer does.
    /// It does not slide across: the screens are apart on the desk, and the person is already
    /// looking where the pointer went.
    private func followPointer() {
        follow = nil
        guard let target = Capturer.screenUnderPointer(),
            target.displayID != screen?.displayID
        else { return }
        screen = target
        layout(arriving: stack.newestFirst.compactMap { panels[$0] })
    }

    /// Arrivals rise into their slots and fade in; the others slide to their new slots at the
    /// same time, so the person sees where each one went. With Reduce Motion, nothing travels:
    /// arrivals only fade in and the others jump.
    private func layout(arriving: [ThumbnailPanel] = []) {
        guard let visible = screen?.visibleFrame else { return }
        let reduced = Motion.reduced
        var slots: [(ThumbnailPanel, NSPoint)] = []
        var y = visible.minY + Self.margin
        for id in stack.newestFirst {
            guard let panel = panels[id] else { continue }
            slots.append((panel, NSPoint(x: visible.minX + Self.margin, y: y)))
            y += panel.frame.height + Self.spacing
        }

        let arrives = { (panel: ThumbnailPanel) in arriving.contains { $0 === panel } }
        let arrivals = slots.filter { arrives($0.0) }
        if !arrivals.isEmpty {
            for (panel, slot) in arrivals {
                panel.setFrameOrigin(reduced ? slot : NSPoint(x: slot.x, y: slot.y - Motion.rise))
                panel.alphaValue = 0
                panel.orderFrontRegardless()
            }
            Motion.run(Motion.base, Motion.easeOut) {
                for (panel, slot) in arrivals {
                    panel.animator().alphaValue = 1
                    if !reduced {
                        panel.animator().setFrame(panel.frame(at: slot), display: true)
                    }
                }
            }
        }

        let moving = slots.filter { !arrives($0.0) && $0.0.frame.origin != $0.1 }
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
