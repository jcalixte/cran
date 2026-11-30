# Cran dev tasks — run `just` to list them.

tap := env_var_or_default("CRAN_TAP", justfile_directory() / ".." / "homebrew-tap")

_default:
    @just --list

# Format, the pure rules, and the Compression on the fixture.
test:
    swift format lint --strict --recursive Sources Tests Package.swift
    swift test
    swift build
    "$(swift build --show-bin-path)/Cran" compress Tests/Fixtures/ui.png "${TMPDIR:-/tmp}/cran-fixture.png"

# build/Cran.app, signed with whatever identity this keychain holds.
build:
    ./scripts/build.sh debug

# Resources/AppIcon.icns from Resources/AppIcon.svg. Commit both.
icon:
    ./scripts/icon.sh

# Build, copy to /Applications, launch.
install:
    ./scripts/install.sh

# Signed with the Developer ID, notarized, stapled, zipped.
release:
    ./scripts/release.sh

# Bump Info.plist, build, notarize, tag, release, cask: `just publish patch` (minor, major, or X.Y.Z).
publish version notes="":
    CRAN_TAP="{{tap}}" ./scripts/publish.sh {{version}} {{notes}}

# The half after the zip, for a release whose notarization outlived the wait.
ship version notes="":
    CRAN_TAP="{{tap}}" ./scripts/publish.sh --ship-only {{version}} {{notes}}

# Temporary: quit and remove CleanShot X, its permissions and leftovers. Asks before deleting.
uninstall-cleanshot:
    ./scripts/uninstall-cleanshot.sh
