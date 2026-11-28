#!/bin/bash
# Uninstall CleanShot X from macOS. Lists everything before deleting and asks first.
set -u

APP_NAME="CleanShot X"
FALLBACK_ID="pl.maketheweb.cleanshotx"

[[ "$(uname)" == "Darwin" ]] || { echo "This script is for macOS."; exit 1; }

confirm() {
  read -r -p "$1 [y/N] " answer
  [[ "$answer" =~ ^[Yy]$ ]]
}

echo "Before going on: if you paid for CleanShot, deactivate the licence in"
echo "Settings → About so the seat is freed. Setapp users: uninstall from Setapp instead."
confirm "Continue?" || exit 0

apps=()
for path in "/Applications/$APP_NAME.app" "$HOME/Applications/$APP_NAME.app" "$HOME/.Trash/$APP_NAME.app"; do
  [[ -d "$path" ]] && apps+=("$path")
done

bundle_ids=("$FALLBACK_ID")
for app in "${apps[@]+"${apps[@]}"}"; do
  id=$(defaults read "$app/Contents/Info" CFBundleIdentifier 2>/dev/null) || continue
  [[ " ${bundle_ids[*]} " == *" $id "* ]] || bundle_ids+=("$id")
done

echo "==> Quitting $APP_NAME"
osascript -e "quit app \"$APP_NAME\"" 2>/dev/null
sleep 2
pkill -x "$APP_NAME" 2>/dev/null

echo "==> Removing the login item"
osascript -e "tell application \"System Events\" to delete login item \"$APP_NAME\"" 2>/dev/null \
  || echo "    no classic login item found"

echo "==> Resetting privacy permissions (Screen Recording, Accessibility, …)"
for id in "${bundle_ids[@]}"; do
  tccutil reset All "$id" >/dev/null 2>&1 && echo "    reset $id" || echo "    nothing to reset for $id"
done

leftovers=("${apps[@]+"${apps[@]}"}")
while IFS= read -r -d '' path; do
  leftovers+=("$path")
done < <(find "$HOME/Library" -maxdepth 3 \( -iname '*cleanshot*' -o -iname "${FALLBACK_ID}*" \) -print0 2>/dev/null)

if (( ${#leftovers[@]} == 0 )); then
  echo "==> No app or leftover files found"
else
  echo "==> Found:"
  printf '    %s\n' "${leftovers[@]}"
  if confirm "Delete all of the above permanently?"; then
    for path in "${leftovers[@]}"; do
      rm -rf "$path" && echo "    deleted $path" || echo "    could not delete $path"
    done
  else
    echo "    kept"
  fi
fi

echo
echo "Done. Two things left to do by hand:"
echo "  1. System Settings → Keyboard → Keyboard Shortcuts… → Screenshots: re-tick the shortcuts."
echo "  2. Restart the Mac so the Login Items list forgets CleanShot."
