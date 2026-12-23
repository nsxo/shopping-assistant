#!/bin/zsh
# Installs or updates the shopping assistant. No password needed, nothing outside your home folder.
#   1. Downloads one zip and checks it is the exact file this script was made for.
#   2. Puts it in "Shopping Assistant" in your home folder. Your settings and saved searches are kept.
#   3. Adds a Shopping icon to your own Applications folder, then opens the welcome page.
set -eu
FROM="${SHOPPING_FROM:-https://nsxo.github.io/shopping-assistant}"
SUM="8ebec8b56741262623c73bd166c473daf2ae5d4dfb4c409f9e59f52e81d0cb2e"
DEST="${SHOPPING_DEST:-$HOME/Shopping Assistant}"
APPS="${SHOPPING_APPS:-$HOME/Applications}"
stop() { print -u2 "\nNot installed: $1"; exit 1; }

[[ "$(uname)" == Darwin ]] || stop "this needs a Mac."
if ! xcode-select -p >/dev/null 2>&1 && ! [[ -x /opt/homebrew/bin/python3 || -x /usr/local/bin/python3 ]]; then
  xcode-select --install >/dev/null 2>&1 || true
  stop "your Mac needs Apple's free developer tools first. A window just opened: press Install, wait for it to finish, then do this again."
fi

work="$(mktemp -d /tmp/shopping-install.XXXXXX)"
trap '/bin/rm -rf -- "$work"' EXIT
print "Downloading..."
curl -fsSL "$FROM/shopping-assistant.zip" -o "$work/a.zip" || stop "the download did not work. Check your internet connection and try again."
[[ "$(shasum -a 256 "$work/a.zip" | cut -d' ' -f1)" == "$SUM" ]] || stop "the download is not the expected file, so it was thrown away. Reload the setup page and try again."
mkdir "$work/new" && unzip -q "$work/a.zip" -d "$work/new"

[[ -e "$DEST" && ! -f "$DEST/Shopping.command" ]] && stop "\"$DEST\" already exists and is something else. Rename it first."
print "Copying to $DEST"
mkdir -p "$DEST/reports" "$APPS"
ditto "$work/new" "$DEST"
chmod +x "$DEST/Shopping.command"

# The icon is made on this Mac. It starts the helper with no window.
if zsh "$DEST/.claude/skills/shopping/scripts/icon.sh" "$DEST" "$APPS"; then
  print "\nDone. To open it later, press Command-Space and type Shopping."
  [[ -n "${SHOPPING_NO_OPEN:-}" ]] || open "$APPS/Shopping.app"
else
  print "\nDone, but without an icon. To open it, double-click Shopping.command in \"$DEST\"."
  [[ -n "${SHOPPING_NO_OPEN:-}" ]] || open "$DEST/Shopping.command"
fi
