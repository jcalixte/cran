# Cran — Specification

What to build, in what order, and how to know each part works. The vocabulary is in
[CONTEXT.md](./CONTEXT.md) and is not repeated here.

## Objective

Replace the part of CleanShot that gets used — ⌘⇧4, ⌘⇧3, the bottom-left preview you drag into an
input — with a menu-bar app whose every **Image** is already compressed when it appears. One user. No
preferences window, no annotation, no video, no cloud.

Success: a ⌘⇧4 of a typical UI lands on the clipboard and in a **Thumbnail** as a PNG at least 60 %
lighter than what `screencapture` wrote, with no difference visible at 100 % zoom, and the
**Thumbnail** is on screen within 500 ms of the selection being released.

## Commands

| Command | Does |
| ------- | ---- |
| `./scripts/setup-signing.sh` | Creates the "Cran Self-Signed" certificate, once per machine, for a Mac without a Developer ID. Screen Recording is granted to a signature; an ad-hoc one changes on every build and the grant goes with it. |
| `./scripts/build.sh [debug\|release]` | Compiles and assembles `build/Cran.app`, signed with the Developer ID if the keychain holds one. |
| `./scripts/install.sh` | Builds, copies to `/Applications`, turns **Start at Login** on, launches. |
| `./scripts/release.sh` | Signs, notarizes, staples, zips `build/Cran-<version>.zip`. `--staple-only` finishes a submission accepted after the wait died. |
| `./scripts/publish.sh <major\|minor\|patch\|X.Y.Z>` | Release, tag, GitHub Release, cask bump in `../homebrew-tap`. `--ship-only` skips the build. |
| `Cran compress <in.png> <out.png>` | The **Compression** from a terminal, printing the saving. What CI runs against the fixture, and the way to tune quality without taking a **Capture**. |
| `Cran shortcuts` | Which of ⌘⇧3 and ⌘⇧4 macOS still answers. Exit 1 when either is still held. |
| `Cran start-at-login [on\|off]` | The menu's **Start at Login**, from a terminal. Prints the state macOS reports afterwards. |
| `swift test` | The pure rules in `CranCore`. |

`just` wraps the common ones: `just test`, `just build`, `just install`, `just publish patch`.

## Project structure

```
cran/
├── Package.swift                 # SwiftPM, no Xcode project
├── Resources/Info.plist          # LSUIElement — menu bar, no Dock icon
├── packaging/cran.rb             # the cask, copied into the tap on the first publish
├── scripts/                      # the shell commands above
├── Sources/CranCore/             # pure and tested: no AppKit, no processes, no disk
│   ├── Refusal.swift
│   ├── Compression.swift         #   the compressor arguments, and what an exit code means
│   ├── ImageName.swift           #   "cran-2026-11-28-11-46-12.png", unique in its folder
│   ├── Expiry.swift              #   which Images are past 24 h
│   ├── Saving.swift              #   "2.4 MB → 380 KB"
│   ├── ThumbnailStack.swift      #   at most three, newest at the bottom
│   └── SystemShortcuts.swift     #   whether macOS still holds ⌘⇧3 / ⌘⇧4
├── Sources/Cran/                 # the AppKit and process edges
│   ├── main.swift                #   GUI, or a command when given arguments
│   ├── AppDelegate.swift         #   wiring: Shortcut → Capture → Compression → Image → Thumbnail
│   ├── HotKeys.swift             #   RegisterEventHotKey for ⌘⇧3 and ⌘⇧4
│   ├── Capturer.swift            #   /usr/sbin/screencapture (ADR 0001)
│   ├── Toolchain.swift           #   finds pngquant and oxipng
│   ├── Compressor.swift          #   runs them
│   ├── ImageStore.swift          #   the Images folder, the 24 h sweep, the clipboard
│   ├── ThumbnailPanel.swift      #   one Thumbnail: drag, click, hover, ✕
│   ├── Thumbnails.swift          #   the stack on screen
│   ├── Motion.swift              #   durations and easings every animation shares
│   ├── MenuBarStatus.swift       #   the icon, red with a reason when something is wrong
│   ├── LoginItem.swift           #   SMAppService.mainApp
│   └── Report.swift
└── Tests/
    ├── CranCoreTests/
    └── Fixtures/ui.png           # a UI-like PNG, the CI check for Compression
```

## Slices

Each slice ends with something runnable. Acceptance is checked on a Mac; this list is the order.

### 0 — The shell

A menu-bar app that launches, shows its icon, and quits from its menu.

- `swift test` passes; `./scripts/build.sh` produces a `Cran.app` whose signature verifies.
- Launched, it shows no Dock icon and one menu-bar item with **Start at Login** and **Quit Cran**.

### 1 — Compression

`Cran compress` reduces a PNG to a palette at full resolution, or recompresses it losslessly when the
palette would cost visible quality, and never writes something heavier than it was given.

- `Cran compress Tests/Fixtures/ui.png /tmp/out.png` prints a saving of at least 60 %, and
  `/tmp/out.png` has the fixture's pixel dimensions.
- A photo-like PNG the palette cannot reach the quality floor on is compressed losslessly instead,
  and says so.
- With `pngquant` or `oxipng` missing, it **Refuses**, naming which and how to install it.

### 2 — Capture to clipboard

⌘⇧4 and ⌘⇧3 take a **Capture** through `screencapture`, compress it, put it in the Images folder and
its picture on the clipboard.

- ⌘⇧4, drag, release: ⌘V in Slack pastes the compressed PNG. Space during ⌘⇧4 takes a **Window
  Capture**. Escape leaves nothing behind.
- ⌘⇧3 captures the screen the pointer is on.
- Without the Screen Recording grant, the first **Capture** asks for it and is **Refused**, with
  the System Settings path in the menu.
- No uncompressed PNG is left in the Images folder, whatever happened.

### 3 — The Thumbnail

- Appears bottom-left of the screen it was captured on, showing the **Image** and its saving.
- When the pointer goes to another screen and stays there 250 ms, the stack moves to that screen's
  bottom-left. Dragging a **Thumbnail** across screens leaves the stack where it is.
- Dragging it into a browser input, Slack or Linear **Hands Over** the **Image**; it disappears
  when the drop is accepted and stays when it is not.
- Clicking opens the **Image**. ✕ on hover dismisses it.
- Gone 6 s after appearing; hovering holds it, and leaving starts a fresh 6 s.
- Three **Captures** in a row stack upwards, newest at the bottom; a fourth pushes the oldest out.
- Typing in the frontmost app is never interrupted by a **Thumbnail** appearing.

### 4 — The edges

- With ⌘⇧3 or ⌘⇧4 still on in macOS, the icon is red and the menu names it, with a button to
  Keyboard Shortcuts. Turning them off clears it within 10 s, without restarting Cran.
- An **Image** older than 24 h is deleted at launch and at every **Capture**.
- **Start at Login** is turned on at the first launch only; the menu toggle holds afterwards.
- **Open Images Folder** in the menu shows the folder in Finder.

### 5 — Shipping

- CI on `macos-15`: format check, `swift test`, release build, bundle assembly and verification,
  `Cran compress` on the fixture.
- `just publish patch` (or `minor`, `major`, an explicit `X.Y.Z`) notarizes, tags, releases on GitHub, and adds `Casks/cran.rb` to the tap.
- `brew install --cask jcalixte/tap/cran` on a clean Mac pulls `pngquant` and `oxipng` and
  launches.

## Boundaries

- **Always:** compress before anything is shown; keep `CranCore` free of AppKit, processes and the
  disk; sign with a stable identity.
- **Ask first:** a new dependency, a new **Shortcut**, any setting.
- **Never:** keep or show an uncompressed screenshot; write to another application's preferences;
  take keyboard focus from a **Thumbnail**.
