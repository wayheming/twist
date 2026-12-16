#!/bin/zsh
# Збирає build/Twist.app із SwiftPM-бінарника (без Xcode IDE).
#   ./build.sh            release
#   ./build.sh debug      debug
set -euo pipefail
cd "$(dirname "$0")"

CONFIG=${1:-release}
swift build -c "$CONFIG"
BIN="$(swift build -c "$CONFIG" --show-bin-path)/Twist"

APP=build/Twist.app
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/Twist"
cp Info.plist "$APP/Contents/Info.plist"
cp branding/png/twist-wordmark-dark.png "$APP/Contents/Resources/wordmark.png"
cp branding/png/twist-menubar@2x.png "$APP/Contents/Resources/menubar.png"
if [[ -f Resources/triki.png ]]; then
  cp Resources/triki.png "$APP/Contents/Resources/triki.png"
else
  echo "⚠️  Resources/triki.png немає — у вікні буде заглушка замість фото капсули"
fi

# Іконка апки
ICONSET="$(mktemp -d)/AppIcon.iconset"
mkdir -p "$ICONSET"
for s in 16 32 128 256 512; do
  sips -z $s $s branding/png/twist-icon-1024.png --out "$ICONSET/icon_${s}x${s}.png" >/dev/null
  sips -z $((s * 2)) $((s * 2)) branding/png/twist-icon-1024.png --out "$ICONSET/icon_${s}x${s}@2x.png" >/dev/null
done
iconutil -c icns "$ICONSET" -o "$APP/Contents/Resources/AppIcon.icns"

# Підпис: стабільний сертифікат «Twist Dev» (дозвіл Accessibility не злітає після перезбірки), інакше ad-hoc.
IDENTITY="-"
if security find-identity -p codesigning | grep -q "Twist Dev"; then IDENTITY="Twist Dev"; fi
codesign --force --sign "$IDENTITY" "$APP"
echo "✅ $APP (підпис: $IDENTITY)"
