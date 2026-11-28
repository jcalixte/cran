# Delegate the Capture to the system's `screencapture`

Cran does not draw its own selection. ⌘⇧4 runs `/usr/sbin/screencapture -i -x` and ⌘⇧3 runs it
without `-i`; Cran only takes over once the PNG exists, for **Compression** and the **Thumbnail**.
The selection UI is therefore exactly macOS's own, and Space switches to a **Window Capture** at no
cost.

## Considered Options

- **Our own overlay on ScreenCaptureKit** — full control over the selection (magnifier, guides),
  but several hundred lines of AppKit across screens, Retina scaling, Spaces and full-screen apps:
  the hardest part of CleanShot, for a tool meant to be simple. Rejected.

## Consequences

- The selection cannot be customised, and each **Capture** pays for one process launch (~100 ms).
- Screen Recording is still asked of Cran, as the responsible process, so a stable signing identity
  matters exactly as it does for Starkit's Accessibility grant.
- Moving to our own overlay later replaces only the step that produces the PNG.
