#!/bin/zsh
# Installs or updates the shopping assistant. No password needed, nothing outside your home folder.
#   1. Downloads one zip and checks it is the exact file this script was made for.
#   2. Puts it in "Shopping Assistant" in your home folder. Your settings and saved searches are kept.
#   3. Adds a Shopping icon to your own Applications folder, then opens the welcome page.
set -eu
FROM="${SHOPPING_FROM:-https://nsxo.github.io/shopping-assistant}"
SUM="ee4f397fefb13b303572ae6a1c4efc9c291a8ba01eb3b9edaa6626fb77d52999"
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

# The icon is made on this Mac, and only opens Shopping.command.
app="$APPS/Shopping.app"
if [[ ! -e "$app" || -f "$app/Contents/Resources/shopping-assistant" ]]; then
  osacompile -o "$work/Shopping.app" -e 'on run' -e "do shell script \"open \" & quoted form of \"${${DEST//\\/\\\\}//\"/\\\"}/Shopping.command\"" -e 'end run' >/dev/null 2>&1 || stop "the Shopping icon could not be made. You can still double-click Shopping.command in \"$DEST\"."
  plutil -remove CFBundleIconName "$work/Shopping.app/Contents/Info.plist" 2>/dev/null || true
  touch "$work/Shopping.app/Contents/Resources/shopping-assistant"
  cp "$DEST/.claude/skills/shopping/icon.icns" "$work/Shopping.app/Contents/Resources/applet.icns"
  /bin/rm -f "$work/Shopping.app/Contents/Resources/Assets.car"
  codesign --force -s - "$work/Shopping.app" 2>/dev/null || true
  ditto "$work/Shopping.app" "$app"
fi

print "\nDone. To open it later, press Command-Space and type Shopping."
[[ -n "${SHOPPING_NO_OPEN:-}" ]] || open "$DEST/Shopping.command"
