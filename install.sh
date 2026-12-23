#!/bin/zsh
# Installs or updates the shopping assistant. No password needed, nothing outside your home folder.
#   1. Downloads one zip and checks it is the exact file this script was made for.
#   2. Puts it in "Shopping Assistant" in your home folder. Your settings and saved searches are kept.
#   3. Adds a Shopping icon to your own Applications folder, then opens the welcome page.
set -eu
FROM="${SHOPPING_FROM:-https://nsxo.github.io/shopping-assistant}"
SUM="e22c634650ec84b8154a6d7f859892ae240aaf7a39d6e508044075a5701c764e"
DEST="${SHOPPING_DEST:-$HOME/Shopping Assistant}"
APPS="${SHOPPING_APPS:-$HOME/Applications}"
stop() { print -u2 "\nNot installed: $1"; exit 1; }

[[ "$(uname)" == Darwin ]] || stop "this needs a Mac."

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

# A Mac without Python gets a private copy inside the folder (python-build-standalone, from GitHub). Nothing else on the Mac changes.
if [[ -n "${SHOPPING_OWN_PYTHON:-}" ]] || ! { xcode-select -p >/dev/null 2>&1 || [[ -x /opt/homebrew/bin/python3 || -x /usr/local/bin/python3 ]] }; then
  if ! "$DEST/.python/bin/python3" -c '' 2>/dev/null; then
    print "Adding Python (22 MB)..."
    case "$(uname -m)" in
      arm64) chip=aarch64 want=d48c41b0e03bb060c3a87e18b00e4b1947671fb0286fa6c9066e1637f40c82c8 ;;
      *) chip=x86_64 want=f42a1c210e73a27dcbecb5bafc0ef6733b5d9f2606c73fc714ecef3e3428cfc0 ;;
    esac
    curl -fsSL "https://github.com/astral-sh/python-build-standalone/releases/download/20261215/cpython-3.13.18%2B20261215-$chip-apple-darwin-install_only_stripped.tar.gz" -o "$work/p.tgz" || stop "Python did not download. Check your internet connection and try again."
    [[ "$(shasum -a 256 "$work/p.tgz" | cut -d' ' -f1)" == "$want" ]] || stop "the Python download is not the expected file, so it was thrown away. Try again."
    mkdir "$work/py" && tar -xzf "$work/p.tgz" -C "$work/py"
    ditto "$work/py/python" "$DEST/.python"
  fi
fi
chmod +x "$DEST/Shopping.command"

# The icon is made on this Mac. It starts the helper with no window.
if zsh "$DEST/.claude/skills/shopping/scripts/icon.sh" "$DEST" "$APPS"; then
  print "\nDone. To open it later, press Command-Space and type Shopping."
  [[ -n "${SHOPPING_NO_OPEN:-}" ]] || open "$APPS/Shopping.app"
else
  print "\nDone, but without an icon. To open it, double-click Shopping.command in \"$DEST\"."
  [[ -n "${SHOPPING_NO_OPEN:-}" ]] || open "$DEST/Shopping.command"
fi
