import AppKit

/// One **Thumbnail**. A non-activating panel, so it never takes focus from what the person is
/// typing in.
@MainActor
final class ThumbnailPanel: NSPanel {
    static let size = NSSize(width: 220, height: 170)
    static let lifetime: TimeInterval = 6

    /// Asks the stack to take this one off screen: after 6 s, a **Hand Over**, or ✕.
    var onDismiss: ((ThumbnailPanel) -> Void)?

    private var countdown: Timer?

    /// A convenience init, so the subclass keeps NSWindow's designated ones and owes no coder init.
    convenience init(image: URL, picture: NSImage, saving: String) {
        self.init(
            contentRect: NSRect(origin: .zero, size: Self.size),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        isFloatingPanel = true
        level = .statusBar
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        contentView = ThumbnailView(image: image, picture: picture, saving: saving, panel: self)
    }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }

    /// A fresh 6 s, never the remainder of the last one.
    func startCountdown() {
        countdown?.invalidate()
        countdown = Timer.scheduledTimer(withTimeInterval: Self.lifetime, repeats: false) {
            [weak self] _ in
            MainActor.assumeIsolated { self?.dismiss() }
        }
    }

    func holdCountdown() {
        countdown?.invalidate()
        countdown = nil
    }

    func dismiss() {
        onDismiss?(self)
    }

    /// Off screen for good, fading where it stands while the stack closes the gap. Called by the
    /// stack, never by the panel itself.
    func retire() {
        holdCountdown()
        onDismiss = nil
        ignoresMouseEvents = true
        Motion.run(Motion.exit, Motion.easeOut) {
            animator().alphaValue = 0
        } then: { [weak self] in
            self?.orderOut(nil)
        }
    }
}

@MainActor
private final class ThumbnailView: NSView, NSDraggingSource {
    private let image: URL
    private let picture: NSImage
    private weak var panel: ThumbnailPanel?
    private let close = NSButton()
    private let preview = NSImageView()
    private var pressedAt: NSPoint?
    private var dragging = false

    /// How far the pointer moves before a press becomes a drag rather than a click.
    private static let dragThreshold: CGFloat = 4

    init(image: URL, picture: NSImage, saving: String, panel: ThumbnailPanel) {
        self.image = image
        self.picture = picture
        self.panel = panel
        super.init(frame: NSRect(origin: .zero, size: ThumbnailPanel.size))

        let background = Glass.make(frame: bounds)
        background.autoresizingMask = [.width, .height]
        addSubview(background)

        preview.frame = NSRect(x: 10, y: 32, width: bounds.width - 20, height: bounds.height - 42)
        preview.image = picture
        preview.imageScaling = .scaleProportionallyUpOrDown
        preview.wantsLayer = true
        preview.layer?.cornerRadius = 6
        preview.layer?.masksToBounds = true
        addSubview(preview)

        let label = NSTextField(labelWithString: saving)
        label.font = .monospacedDigitSystemFont(ofSize: 12, weight: .medium)
        label.textColor = .labelColor
        label.alignment = .center
        label.frame = NSRect(x: 10, y: 8, width: bounds.width - 20, height: 18)
        addSubview(label)

        // A white cross on a dark disc, not a tinted glyph: it sits on the picture, which can be
        // any colour, and must read on white and on black alike.
        let closeLook = NSImage.SymbolConfiguration(pointSize: 16, weight: .semibold)
            .applying(
                NSImage.SymbolConfiguration(paletteColors: [
                    .white, NSColor.black.withAlphaComponent(0.7),
                ]))
        close.image = NSImage(
            systemSymbolName: "xmark.circle.fill", accessibilityDescription: "Dismiss"
        )?.withSymbolConfiguration(closeLook)
        close.isBordered = false
        let lift = NSShadow()
        lift.shadowColor = NSColor.black.withAlphaComponent(0.35)
        lift.shadowBlurRadius = 3
        lift.shadowOffset = NSSize(width: 0, height: -1)
        close.shadow = lift
        close.frame = NSRect(x: 4, y: bounds.height - 26, width: 22, height: 22)
        close.target = self
        close.action = #selector(dismiss)
        close.wantsLayer = true
        close.alphaValue = 0
        addSubview(close)

        addTrackingArea(
            NSTrackingArea(
                rect: .zero,
                options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect],
                owner: self,
                userInfo: nil
            ))
    }

    required init?(coder: NSCoder) { nil }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    // Held while the pointer is over the Thumbnail; a fresh 6 s starts when it leaves.
    override func mouseEntered(with event: NSEvent) {
        panel?.holdCountdown()
        showClose(true)
    }

    override func mouseExited(with event: NSEvent) {
        showClose(false)
        guard !dragging else { return }
        panel?.startCountdown()
    }

    override func mouseDown(with event: NSEvent) {
        pressedAt = event.locationInWindow
        dragging = false
        press(true)
    }

    override func mouseDragged(with event: NSEvent) {
        guard !dragging, let pressedAt else { return }
        let point = event.locationInWindow
        let moved = hypot(point.x - pressedAt.x, point.y - pressedAt.y)
        guard moved >= Self.dragThreshold else { return }
        dragging = true
        press(false)

        // The file, not its pixels: an input receiving it uploads the Image under its own name.
        let item = NSDraggingItem(pasteboardWriter: image as NSURL)
        item.setDraggingFrame(bounds.insetBy(dx: 10, dy: 10), contents: picture)
        beginDraggingSession(with: [item], event: event, source: self)
    }

    override func mouseUp(with event: NSEvent) {
        defer { pressedAt = nil }
        press(false)
        guard !dragging, pressedAt != nil else { return }
        NSWorkspace.shared.open(image)
    }

    func draggingSession(
        _ session: NSDraggingSession, sourceOperationMaskFor context: NSDraggingContext
    ) -> NSDragOperation {
        context == .outsideApplication ? .copy : []
    }

    /// Accepted: the Image is **Handed Over** and the Thumbnail goes. Refused: it stays, and the
    /// pointer has left it, so a fresh 6 s starts.
    func draggingSession(
        _ session: NSDraggingSession, endedAt screenPoint: NSPoint, operation: NSDragOperation
    ) {
        dragging = false
        if operation.isEmpty {
            showClose(false)
            panel?.startCountdown()
        } else {
            panel?.dismiss()
        }
    }

    /// A fade, not a pop: a pointer sweeping across the stack would otherwise blink it.
    private func showClose(_ shown: Bool) {
        Motion.run(Motion.fast, Motion.easeOut) {
            close.animator().alphaValue = shown ? 1 : 0
        }
    }

    /// The picture sinks into the glass while held and settles back on release. Each change
    /// starts from where the last one is, so a quick click never jumps. The Image opens at once
    /// on release; the settle plays behind it.
    private func press(_ down: Bool) {
        if Motion.reduced {
            Motion.run(Motion.fast, Motion.easeOut) {
                preview.animator().alphaValue = down ? Motion.pressDim : 1
            }
            return
        }
        guard let layer = preview.layer else { return }
        let target = down ? Self.sunk(around: preview.bounds) : CATransform3DIdentity
        let settle = CABasicAnimation(keyPath: "transform")
        let current = layer.presentation()?.transform ?? layer.transform
        settle.fromValue = NSValue(caTransform3D: current)
        settle.toValue = NSValue(caTransform3D: target)
        settle.duration = down ? Motion.fast : Motion.base
        settle.timingFunction = Motion.easeOut
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        layer.transform = target
        layer.add(settle, forKey: "press")
        CATransaction.commit()
    }

    /// A layer-backed view's layer is anchored at its corner, so the scale is wrapped in a move to
    /// the centre and back.
    private static func sunk(around bounds: NSRect) -> CATransform3D {
        let toCentre = CATransform3DMakeTranslation(-bounds.midX, -bounds.midY, 0)
        let scale = CATransform3DMakeScale(Motion.press, Motion.press, 1)
        let back = CATransform3DMakeTranslation(bounds.midX, bounds.midY, 0)
        return CATransform3DConcat(CATransform3DConcat(toCentre, scale), back)
    }

    @objc private func dismiss() {
        panel?.dismiss()
    }
}

/// The Thumbnail's background: Liquid Glass on macOS 26, and on earlier systems a translucent
/// material behind a thin bright rim with a soft sheen at the top, so its edge reads on any
/// wallpaper.
@MainActor
private enum Glass {
    static let cornerRadius: CGFloat = 12

    static func make(frame: NSRect) -> NSView {
        #if compiler(>=6.2)
            if #available(macOS 26, *) {
                let glass = NSGlassEffectView(frame: frame)
                glass.cornerRadius = cornerRadius
                return glass
            }
        #endif
        let material = NSVisualEffectView(frame: frame)
        material.material = .hudWindow
        material.blendingMode = .behindWindow
        material.state = .active
        material.wantsLayer = true
        material.layer?.cornerRadius = cornerRadius
        material.layer?.masksToBounds = true

        let rim = Rim(frame: material.bounds)
        rim.autoresizingMask = [.width, .height]
        material.addSubview(rim)
        return material
    }

    /// Light catching the glass: a hairline edge and a sheen that fades out by mid-height.
    private final class Rim: NSView {
        override init(frame: NSRect) {
            super.init(frame: frame)
            wantsLayer = true
            guard let layer else { return }
            layer.cornerRadius = Glass.cornerRadius
            layer.borderWidth = 1
            layer.borderColor = NSColor.white.withAlphaComponent(0.18).cgColor

            let sheen = CAGradientLayer()
            sheen.frame = layer.bounds
            sheen.cornerRadius = Glass.cornerRadius
            sheen.colors = [
                NSColor.white.withAlphaComponent(0.12).cgColor,
                NSColor.white.withAlphaComponent(0).cgColor,
            ]
            // Layer coordinates run bottom-up here: the sheen starts at the top edge.
            sheen.startPoint = CGPoint(x: 0.5, y: 1)
            sheen.endPoint = CGPoint(x: 0.5, y: 0.5)
            layer.addSublayer(sheen)
        }

        required init?(coder: NSCoder) { nil }

        /// Decoration only: clicks and drags go to the Thumbnail beneath.
        override func hitTest(_ point: NSPoint) -> NSView? { nil }
    }
}
