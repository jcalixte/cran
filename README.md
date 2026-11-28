<img src="Resources/AppIcon.svg" width="128" alt="Cran icon">

# Cran

A keyboard-driven macOS screenshot tool that compresses every image before handing it over. ⌘⇧4
for an area (Space for a window), ⌘⇧3 for the screen under the pointer. The compressed PNG lands
on the clipboard and in a thumbnail bottom-left that you drag into any input.

## Requirements

- macOS 14 or later
- `pngquant` and `oxipng` (`brew install pngquant oxipng`)
- Xcode Command Line Tools, only to build it yourself

## Install

```sh
brew install --cask jcalixte/tap/cran
```

Or from source: `./scripts/setup-signing.sh` once, then `./scripts/install.sh`.

## First launch

- **Turn off macOS's own screenshot shortcuts**: System Settings → Keyboard → Keyboard Shortcuts →
  Screenshots, untick ⌘⇧3 and ⌘⇧4. Until you do, the menu-bar icon is red and says so.
- **Screen Recording** is asked for at the first Capture. Grant it, then quit and reopen Cran.
- **Start at Login** is turned on once; toggle it from the menu afterwards.

## By design

- The shortcuts are fixed. There is no preferences window.
- Images only: no video, no GIF, no annotation, no cloud.
- An Image lives 24 hours in `~/Library/Caches/dev.apoena.cran/Images`, then it is deleted.
  Dragging it into an input hands over a copy that outlives it.
- No uncompressed screenshot is ever kept or shown. Without `pngquant` or `oxipng`, a Capture is
  refused rather than saved heavy.

<!-- docs:start -->
## Documentation

- [CONTEXT.md](./CONTEXT.md) — the ubiquitous language: **Capture**, **Image**, **Compression**,
  **Thumbnail**, **Hand Over**
- [SPEC.md](./SPEC.md) — commands, structure, build slices and their acceptance criteria
- [docs/adr/0001-delegate-capture-to-screencapture.md](./docs/adr/0001-delegate-capture-to-screencapture.md)
  — why the selection is macOS's own and not drawn by Cran
<!-- docs:end -->

## Licence

MIT — see [LICENSE](./LICENSE).
