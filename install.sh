#!/bin/sh
# Installs or updates Pegboard:
#   curl -fsSL https://raw.githubusercontent.com/oguzcicekdal/pegboard/main/install.sh | sh
# For testing a local build: sh install.sh build/Pegboard-1.3.0.dmg
set -eu

main() {
  REPO=https://github.com/oguzcicekdal/pegboard
  # Only an app signed with Pegboard's own certificate is installed.
  SIGNER='identifier "local.pegboard.clipboard" and certificate leaf = H"f26dd825b4ea7c0237c6b77cf07d51419bb063e1"'
  SYSTEM=/Applications
  USER_APPS="$HOME/Applications"

  [ "$(uname)" = Darwin ] && [ "$(sw_vers -productVersion | cut -d. -f1)" -ge 13 ] ||
    fail "Pegboard needs macOS 13 or later." "Pegboard için macOS 13 veya üstü gerekir."

  TMP=$(mktemp -d)
  trap 'hdiutil detach -quiet "$TMP/disk" 2>/dev/null || true; rm -rf "$TMP"' EXIT
  DMG=${1:-}
  if [ -z "$DMG" ]; then
    say "Downloading Pegboard…" "Pegboard indiriliyor…"
    TAG=$(curl -fsSLI -o /dev/null -w '%{url_effective}' "$REPO/releases/latest")
    TAG=${TAG##*/}
    DMG="$TMP/Pegboard.dmg"
    curl -fsSL -o "$DMG" "$REPO/releases/download/$TAG/Pegboard-${TAG#v}.dmg" ||
      fail "Download failed. Check your connection and try again." "İndirilemedi. Bağlantını denetleyip yeniden dene."
  fi

  mkdir "$TMP/disk"
  hdiutil attach -quiet -nobrowse -readonly -mountpoint "$TMP/disk" "$DMG" < /dev/null
  codesign --verify --strict -R="$SIGNER" "$TMP/disk/Pegboard.app" 2>/dev/null ||
    fail "The download isn't signed by Pegboard. Nothing was installed." "İndirilen dosyanın imzası Pegboard'a ait değil. Hiçbir şey kurulmadı."

  # Keep an existing install where it is.
  DEST=$SYSTEM
  if [ ! -w "$SYSTEM" ] || { [ -d "$USER_APPS/Pegboard.app" ] && [ ! -d "$SYSTEM/Pegboard.app" ]; }; then DEST=$USER_APPS; fi
  mkdir -p "$DEST"
  NEW="$DEST/.Pegboard-new.app"
  rm -rf "$NEW"
  ditto "$TMP/disk/Pegboard.app" "$NEW"
  pkill -x -U "$(id -u)" Pegboard && sleep 1 || true
  rm -rf "$DEST/Pegboard.app"
  mv "$NEW" "$DEST/Pegboard.app"
  open "$DEST/Pegboard.app"
  say "Pegboard is installed and open. Press Command twice to see what you copy." "Pegboard kuruldu ve açıldı. Kopyaladıklarını görmek için Command tuşuna iki kez bas."
}

say() { case "${LANG:-}" in tr*) echo "$2" ;; *) echo "$1" ;; esac; }
fail() { say "$@" >&2; exit 1; }

main "$@"
