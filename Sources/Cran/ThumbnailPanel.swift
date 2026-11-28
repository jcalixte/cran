import AppKit
import CranCore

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
    convenience init(image: URL, picture: NSImage, before: Int, after: Int) {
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
        contentView = ThumbnailView(
            image: image, picture: picture, before: before, after: after, panel: self)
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

    private static let padding: CGFloat = 8
    private static let captionHeight: CGFloat = 18
    private static let captionGap: CGFloat = 6

    init(image: URL, picture: NSImage, before: Int, after: Int, panel: ThumbnailPanel) {
        self.image = image
        self.picture = picture
        self.panel = panel
        super.init(frame: NSRect(origin: .zero, size: ThumbnailPanel.size))

        let background = Glass.make(frame: bounds)
        background.autoresizingMask = [.width, .height]
        addSubview(background)

        let area = NSRect(
            x: Self.padding, y: Self.padding + Self.captionHeight + Self.captionGap,
            width: bounds.width - 2 * Self.padding,
            height: bounds.height - 2 * Self.padding - Self.captionHeight - Self.captionGap)
        // Sized to the picture rather than letterboxed in the area, so the rounded corners and the
        // hairline edge belong to the picture, not to empty glass around it.
        preview.frame = Self.fitted(picture.size, in: area)
        preview.image = picture
        preview.imageScaling = .scaleAxesIndependently
        preview.wantsLayer = true
        preview.layer?.cornerRadius = Glass.cornerRadius - Self.padding
        preview.layer?.masksToBounds = true
        preview.layer?.borderWidth = 0.5
        preview.layer?.borderColor = NSColor.black.withAlphaComponent(0.15).cgColor
        addSubview(preview)

        let caption = NSTextField(
            labelWithAttributedString: Self.caption(
                before: before, after: after, width: area.width))
        caption.frame = NSRect(
            x: Self.padding, y: Self.padding, width: area.width, height: Self.captionHeight)
        addSubview(caption)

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
        // Pinned to the picture's top-left corner, wherever the fit put it.
        close.frame = NSRect(
            x: max(2, preview.frame.minX - 6), y: min(bounds.height - 24, preview.frame.maxY - 16),
            width: 22, height: 22)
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
        item.setDraggingFrame(preview.frame, contents: picture)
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

    /// The largest rect of the picture's proportions that fits the area, centred in it.
    private static func fitted(_ size: NSSize, in area: NSRect) -> NSRect {
        guard size.width > 0, size.height > 0 else { return area }
        let scale = min(area.width / size.width, area.height / size.height)
        let width = max(1, (size.width * scale).rounded())
        let height = max(1, (size.height * scale).rounded())
        return NSRect(
            x: (area.midX - width / 2).rounded(), y: (area.midY - height / 2).rounded(),
            width: width, height: height)
    }

    /// `−80%` as the headline, then `506 KB → 102 KB` quieter and flush right, on one baseline.
    /// With nothing saved, only the sizes.
    private static func caption(before: Int, after: Int, width: CGFloat) -> NSAttributedString {
        let paragraph = NSMutableParagraphStyle()
        // Short of the edge by the label's line-fragment padding, or the sizes wrap.
        paragraph.tabStops = [NSTextTab(textAlignment: .right, location: width - 4)]
        paragraph.lineBreakMode = .byClipping
        let line = NSMutableAttributedString()
        let percent = Saving.percent(before: before, after: after)
        if percent > 0 {
            line.append(
                NSAttributedString(
                    string: "−\(percent)%",
                    attributes: [
                        .font: NSFont.monospacedDigitSystemFont(ofSize: 13, weight: .semibold),
                        .foregroundColor: NSColor.labelColor,
                    ]))
        }
        line.append(
            NSAttributedString(
                string: "\t" + Saving.line(before: before, after: after),
                attributes: [
                    .font: NSFont.monospacedDigitSystemFont(ofSize: 11, weight: .regular),
                    .foregroundColor: NSColor.secondaryLabelColor,
                ]))
        line.addAttribute(
            .paragraphStyle, value: paragraph, range: NSRange(location: 0, length: line.length))
        return line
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
    static let cornerRadius: CGFloat = 14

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
