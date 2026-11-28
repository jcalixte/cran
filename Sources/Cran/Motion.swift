import AppKit
import QuartzCore

/// The one rhythm every Cran animation shares. Short and plain: a **Thumbnail** comes several
/// times a session, so it must read as calm, never as a show.
@MainActor
enum Motion {
    static let fast: TimeInterval = 0.12
    static let base: TimeInterval = 0.2
    /// Exits are ~70 % of the enter: the person has already moved on.
    static let exit: TimeInterval = 0.14

    /// How far a **Thumbnail** rises as it appears.
    static let rise: CGFloat = 8

    /// How far the picture sinks into the glass under a press, before it opens.
    static let press: CGFloat = 0.97
    /// Reduce Motion's stand-in for the press: the picture dims instead of sinking.
    static let pressDim: CGFloat = 0.8

    /// Entering and leaving: responds at once, settles softly.
    static let easeOut = CAMediaTimingFunction(controlPoints: 0.22, 1, 0.36, 1)
    /// Something already on screen that moves.
    static let easeInOut = CAMediaTimingFunction(controlPoints: 0.65, 0, 0.35, 1)

    /// Read at each animation, so flipping the setting applies without a relaunch.
    static var reduced: Bool {
        NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
    }

    static func run(
        _ duration: TimeInterval,
        _ timing: CAMediaTimingFunction,
        _ changes: () -> Void,
        then completion: (@MainActor () -> Void)? = nil
    ) {
        NSAnimationContext.runAnimationGroup { context in
            context.duration = duration
            context.timingFunction = timing
            changes()
        } completionHandler: {
            MainActor.assumeIsolated { completion?() }
        }
    }
}
