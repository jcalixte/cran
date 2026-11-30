# Cran

A keyboard-driven macOS screenshot tool that compresses every image before handing it over. A
deliberately small alternative to CleanShot: images only, fixed shortcuts, no preferences window.

## Language

**Capture**:
One screenshot, taken by pressing a **Shortcut**. A **Capture** is an **Area Capture**, a
**Window Capture** or a **Fullscreen Capture**; there are no other kinds.
_Avoid_: screenshot (in code and docs), snap, grab, shot

**Area Capture**:
A **Capture** of a rectangle the person drags out on screen. ⌘⇧4.
_Avoid_: region, selection, crop

**Window Capture**:
A **Capture** of one window, reached by pressing Space during an **Area Capture** and clicking the
window. Not a **Shortcut** of its own.
_Avoid_: app capture, window shot

**Fullscreen Capture**:
A **Capture** of the whole screen the pointer is on. ⌘⇧3.
_Avoid_: full capture, screen capture, display capture

**Compression**:
What every **Capture** goes through before anyone sees it: its colours are reduced to a palette at
full resolution, and it stays a PNG. When reducing would visibly degrade the picture, the
**Compression** is lossless instead. There is no uncompressed original: the person never sees, and
Cran never keeps, anything heavier than the **Image**.
_Avoid_: optimisation, minification, shrinking, quantisation (that is how, not what)

**Image**:
The compressed PNG a **Capture** produces, and the only thing a **Capture** leaves behind. An
**Image** is ephemeral: it goes on the clipboard and lives for 24 hours, then Cran deletes it. It
outlives that only once it has been **Handed Over**.
_Avoid_: screenshot, file, output, result

**Hand Over**:
To give an **Image** to somewhere outside Cran by dragging its **Thumbnail** onto an application's
input, so the receiver holds its own copy. What was **Handed Over** is no longer Cran's to
delete. Pasting is not **Handing Over**: the clipboard holds the picture, not the **Image**.
_Avoid_: export, share, save, send

**Thumbnail**:
The small preview of an **Image** that appears bottom-left of the screen it was captured on, with
how much **Compression** saved, and follows the pointer to another screen. Dragging it **Hands
Over** the **Image**; clicking opens it. It never takes keyboard focus. It goes away 6 s after
appearing, after a successful **Hand Over**, or on ✕; while the pointer is over it, it stays, and
leaving starts the 6 s again. Up to three stack upwards, newest at the bottom.
_Avoid_: preview, overlay, popup, toast, quick access

**Toolchain**:
The compressors Cran borrows from the machine rather than shipping. Cran never chooses their
version.
_Avoid_: dependencies, binaries, tools

**Refusal**:
Cran declining to make a **Capture**, in its own voice, naming why: a missing **Toolchain**, a
missing Screen Recording grant. A **Refusal** never leaves an uncompressed screenshot behind.
_Avoid_: error, failure

**Shortcut**:
One of the two fixed key chords that start a **Capture**: ⌘⇧3 or ⌘⇧4. They are the system's own
screenshot chords, which the person turns off in macOS so Cran can answer them instead. Shortcuts
cannot be changed.
_Avoid_: hotkey, keybinding, chord, trigger
