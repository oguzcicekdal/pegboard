#!/bin/zsh
# Kullanım: ./build.sh          -> build/Pegboard.app
#           ./build.sh install  -> ~/Applications/Pegboard.app olarak kurar
#           ./build.sh dmg      -> build/Pegboard-<sürüm>.dmg (Apple silicon ve Intel)
#           ./build.sh release  -> DMG'yi üretir, README bağlantılarını ve Homebrew tarifini ona göre günceller
#           ./build.sh media    -> README görsellerini Resources/ içine çizer
#           ./build.sh test     -> testleri çalıştırır
set -euo pipefail
cd "${0:A:h}"
mkdir -p build
MODE="${1:-}"
LIB=(Sources/*.swift); LIB=(${LIB:#Sources/main.swift})
if [[ "$MODE" == media ]]; then
  # swiftc, üst düzey kod için dosya adının main.swift olmasını ister.
  mkdir -p build/media; cp Tools/media.swift build/media/main.swift
  # Ayarlar penceresi sürüm numarasını Info.plist'ten okur.
  plutil -create xml1 build/media/Info.plist
  plutil -insert CFBundleShortVersionString -string "$(<VERSION)" build/media/Info.plist
  swiftc $LIB build/media/main.swift -o build/media/media \
    -Xlinker -sectcreate -Xlinker __TEXT -Xlinker __info_plist -Xlinker build/media/Info.plist
  build/media/media Resources; exit
fi
if [[ "$MODE" == test ]]; then
  swiftc $LIB Tests/main.swift -o build/tests
  T="${2:-$(mktemp -d)}"; build/tests "$T"; exit
fi
APP=build/Pegboard.app
VERSION=$(<VERSION)
rm -rf "$APP"; mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp Resources/AppIcon.icns "$APP/Contents/Resources/"
ARCHS=($(uname -m)); [[ "$MODE" == (dmg|release) ]] && ARCHS=(arm64 x86_64)
BINS=()
for A in $ARCHS; do
  swiftc -O -target "$A-apple-macos13.0" Sources/*.swift -o "build/Pegboard-$A"; BINS+=("build/Pegboard-$A")
done
lipo -create $BINS -output "$APP/Contents/MacOS/Pegboard"; rm -f $BINS
cat > "$APP/Contents/Info.plist" <<P
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>local.pegboard.clipboard</string>
<key>CFBundleName</key><string>Pegboard</string>
<key>CFBundleExecutable</key><string>Pegboard</string>
<key>CFBundleIconFile</key><string>AppIcon</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>$VERSION</string>
<key>CFBundleVersion</key><string>$VERSION</string>
<key>CFBundleDevelopmentRegion</key><string>en</string>
<key>CFBundleLocalizations</key><array><string>en</string><string>tr</string></array>
<key>LSMinimumSystemVersion</key><string>13.0</string>
<key>LSUIElement</key><true/>
</dict></plist>
P
# Sabit sertifika varsa onunla imzala: Erişilebilirlik izni güncellemelerde korunur. Yoksa geçici imza.
ID="Pegboard Local Signing"
security find-identity -p codesigning | grep -qF "\"$ID\"" || ID=-
codesign --force --sign "$ID" "$APP"
requirement() { codesign -d -r- "$1" 2>/dev/null | grep designated || true; }
if [[ "$MODE" == install ]]; then
  OLD=$(requirement ~/Applications/Pegboard.app)
  mkdir -p ~/Applications; rm -rf ~/Applications/Pegboard.app; cp -R "$APP" ~/Applications/
  # İmza kimliği değiştiyse eski Erişilebilirlik izni geçersizdir; yeniden sorulsun.
  if [[ "$OLD" != "$(requirement ~/Applications/Pegboard.app)" ]]; then
    tccutil reset Accessibility local.pegboard.clipboard >/dev/null 2>&1 || true
    defaults delete local.pegboard.clipboard askedAX 2>/dev/null || true
    echo "Erişilebilirlik iznini yeniden ver."
  fi
  echo "Kuruldu: ~/Applications/Pegboard.app"
fi
if [[ "$MODE" == (dmg|release) ]]; then
  DMG="build/Pegboard-$VERSION.dmg"
  Tools/dmg.sh "$APP" "$DMG"
fi
if [[ "$MODE" == release ]]; then
  SHA=$(shasum -a 256 "$DMG" | cut -d' ' -f1)
  sed -i '' -E "s|download/v[0-9.]+/Pegboard-[0-9.]+\.dmg|download/v$VERSION/Pegboard-$VERSION.dmg|g" README.md README.tr.md
  sed -i '' -E "s|^  version \".*\"|  version \"$VERSION\"|; s|^  sha256 \".*\"|  sha256 \"$SHA\"|" Casks/pegboard.rb
  echo "README ve Homebrew tarifi güncellendi. GitHub'a tam olarak bu dosyayı yükle: $DMG"
fi
