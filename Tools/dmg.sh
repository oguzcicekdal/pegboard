#!/bin/zsh
# Sürükle-bırak pencereli DMG üretir. Kullanım: Tools/dmg.sh <uygulama.app> <çıktı.dmg>
# Pencere düzenini Finder kaydeder; ilk çalıştırmada macOS, Finder'ı denetleme izni sorabilir.
set -euo pipefail
APP=$1 OUT=$2 T=$(mktemp -d) VOL=
trap '[[ -z "$VOL" ]] || hdiutil detach -quiet "$VOL" || true; rm -rf "$T"' EXIT

# Finder aynı adlı iki diski karıştırır.
[[ ! -e /Volumes/Pegboard ]] || { echo "Önce açık olan Pegboard diskini çıkar." >&2; exit 1; }
diskutil image create blank --format RAW --size 40m --volumeName Pegboard "$T/rw.dmg" >/dev/null
VOL=$(hdiutil attach -noautoopen "$T/rw.dmg" 2>/dev/null | grep -o '/Volumes/.*' | tail -1)
cp -R "$APP" "$VOL/"
ln -s /Applications "$VOL/Applications"
mkdir "$VOL/.background"
cp Resources/dmg-background.tiff "$VOL/.background/background.tiff"

osascript - "$VOL" "${APP:t}" <<'A'
on run {vol, appName}
  set bg to POSIX file (vol & "/.background/background.tiff") as alias
  tell application "Finder"
    set d to (POSIX file vol as alias)
    open d
    set w to container window of d
    set current view of w to icon view
    set toolbar visible of w to false
    set statusbar visible of w to false
    set bounds of w to {300, 200, 900, 628}
    set o to icon view options of w
    set arrangement of o to not arranged
    set icon size of o to 112
    set text size of o to 13
    set background picture of o to bg
    set position of item appName of d to {160, 200}
    set position of item "Applications" of d to {440, 200}
    update d without registering applications
    delay 2
    close w
  end tell
end run
A
sync
for i in {1..10}; do [[ -s "$VOL/.DS_Store" ]] && break; sleep 1; done
[[ -s "$VOL/.DS_Store" ]] || { echo "Pencere düzeni kaydedilemedi" >&2; exit 1; }
rm -rf "$VOL/.fseventsd" "$VOL/.Trashes"
for i in {1..10}; do hdiutil detach -quiet "$VOL" && { VOL=; break; }; sleep 1; done
rm -f "$OUT"
diskutil image create from --format UDZO "$T/rw.dmg" "$OUT" >/dev/null
echo "Hazır: $OUT"
