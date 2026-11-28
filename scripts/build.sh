#!/usr/bin/env bash
# Compiles Cran and assembles build/Cran.app.
#
# Signs with a Developer ID Application identity if the keychain holds one, and with the self-signed
# certificate from setup-signing.sh otherwise. CRAN_IDENTITY overrides both. What matters is that
# the identity does not change between builds: Screen Recording is granted to a signature, and
# changing it costs `tccutil reset ScreenCapture dev.apoena.cran` and a fresh grant.
set -euo pipefail

cd "$(dirname "$0")/.."

IDENTITY="${CRAN_IDENTITY:-}"
if [ -z "$IDENTITY" ]; then
	found="$(security find-identity -v -p codesigning 2>/dev/null |
		sed -n 's/.*"\(Developer ID Application: [^"]*\)".*/\1/p')"
	if [ "$(printf '%s' "$found" | grep -c . || true)" -gt 1 ]; then
		echo "! This keychain holds more than one Developer ID Application identity:" >&2
		echo "$found" | sed 's/^/    /' >&2
		echo "  Set CRAN_IDENTITY to the one that signs Cran." >&2
		exit 1
	fi
	IDENTITY="${found:-Cran Self-Signed}"
fi

# Notarization needs a secure timestamp and the hardened runtime; a self-signed certificate can
# have neither.
case "$IDENTITY" in
"Developer ID Application:"*) SIGN_OPTIONS=(--options runtime --timestamp) ;;
*) SIGN_OPTIONS=(--timestamp=none) ;;
esac

APP="build/Cran.app"
CONFIGURATION="${1:-release}"
# Read from Info.plist: the identifier is part of the designated requirement the grant is bound to.
BUNDLE_ID="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' Resources/Info.plist)"

swift build -c "$CONFIGURATION"
BINARY="$(swift build -c "$CONFIGURATION" --show-bin-path)/Cran"

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BINARY" "$APP/Contents/MacOS/Cran"
cp Resources/Info.plist "$APP/Contents/Info.plist"
cp Resources/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
printf 'APPL????' >"$APP/Contents/PkgInfo"

if security find-certificate -c "$IDENTITY" >/dev/null 2>&1; then
	codesign --force --sign "$IDENTITY" --identifier "$BUNDLE_ID" "${SIGN_OPTIONS[@]}" "$APP"
	echo "✓ Signed with '$IDENTITY' — the Screen Recording grant survives rebuilds."
else
	codesign --force --sign - --identifier "$BUNDLE_ID" "$APP"
	echo "! No '$IDENTITY' certificate found, so this build is signed ad-hoc."
	echo "  Every rebuild changes the signature and drops the Screen Recording grant."
	echo "  Run scripts/setup-signing.sh once to fix that."
fi

echo "→ $APP"
