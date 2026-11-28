#!/usr/bin/env bash
# Builds Cran, replaces /Applications/Cran.app, turns Start at Login on, and launches it.
set -euo pipefail

cd "$(dirname "$0")/.."

for tool in pngquant oxipng; do
	command -v "$tool" >/dev/null || {
		echo "! $tool is not installed: brew install pngquant oxipng" >&2
		exit 1
	}
done

./scripts/build.sh release

osascript -e 'quit app id "dev.apoena.cran"' 2>/dev/null || true
rm -rf /Applications/Cran.app
cp -R build/Cran.app /Applications/Cran.app

/Applications/Cran.app/Contents/MacOS/Cran start-at-login on || true
/Applications/Cran.app/Contents/MacOS/Cran shortcuts || true
open /Applications/Cran.app
echo "✓ /Applications/Cran.app"
