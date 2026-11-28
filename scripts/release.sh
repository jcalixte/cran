#!/usr/bin/env bash
# Signs with the Developer ID, notarizes, staples, and zips build/Cran-<version>.zip.
#
#   ./scripts/release.sh                 build, sign, submit, wait, staple
#   ./scripts/release.sh --staple-only   staple what is in build/, for a submission accepted after
#                                        the wait died. Never rebuild for that: a new signature is
#                                        not the one the ticket was issued for.
#
# Notary credentials are read from the keychain profile $CRAN_NOTARY_PROFILE (cran-notary).
set -euo pipefail

cd "$(dirname "$0")/.."

STAPLE_ONLY=no
if [ "${1:-}" = "--staple-only" ]; then
	STAPLE_ONLY=yes
	shift
fi

PROFILE="${CRAN_NOTARY_PROFILE:-cran-notary}"
CONFIGURATION="${1:-release}"
APP="build/Cran.app"
VERSION="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' Resources/Info.plist)"
ZIP="build/Cran-$VERSION.zip"

staple_and_verify() {
	xcrun stapler staple "$APP"
	rm -f "$ZIP"
	ditto -c -k --sequesterRsrc --keepParent "$APP" "$ZIP"

	xcrun stapler validate "$APP"
	spctl -a -vvv --type exec "$APP"

	echo "→ $ZIP (notarized and stapled)"
}

if [ "$STAPLE_ONLY" = yes ]; then
	if [ ! -d "$APP" ]; then
		echo "! $APP is not there, so there is nothing to staple." >&2
		echo "  --staple-only finishes a submission that was accepted after the wait died; it" >&2
		echo "  cannot recover a build that has been deleted since." >&2
		exit 1
	fi
	staple_and_verify
	exit 0
fi

if ! xcrun notarytool history --keychain-profile "$PROFILE" >/dev/null 2>&1; then
	echo "! No notary credentials are stored under the profile '$PROFILE'." >&2
	echo "  Store them once, with an app-specific password from appleid.apple.com:" >&2
	echo "    xcrun notarytool store-credentials $PROFILE \\" >&2
	echo "      --apple-id <your Apple ID> --team-id <your Team ID> --password <app-specific>" >&2
	exit 1
fi

./scripts/build.sh "$CONFIGURATION"

AUTHORITY="$(codesign -dvvv "$APP" 2>&1 | sed -n 's/^Authority=//p' | head -1)"
case "$AUTHORITY" in
"Developer ID Application:"*) ;;
*)
	echo "! $APP is signed by '${AUTHORITY:-nothing that names an authority}', which" >&2
	echo "  notarization will not accept. A Developer ID Application certificate has to be in" >&2
	echo "  the keychain — see build.sh." >&2
	exit 1
	;;
esac

rm -f "$ZIP"
ditto -c -k --sequesterRsrc --keepParent "$APP" "$ZIP"

if ! xcrun notarytool submit "$ZIP" --keychain-profile "$PROFILE" --wait; then
	echo "! Notarization was refused, or the wait ended before Apple answered." >&2
	echo "  Which one it was, and why, from the submission id printed above:" >&2
	echo "    xcrun notarytool info <submission-id> --keychain-profile $PROFILE" >&2
	echo "    xcrun notarytool log  <submission-id> --keychain-profile $PROFILE" >&2
	echo "  If it says Accepted, finish without rebuilding:" >&2
	echo "    ./scripts/release.sh --staple-only" >&2
	exit 1
fi

staple_and_verify
