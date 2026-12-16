#!/bin/zsh
# Збирає реліз: тести → release-збірка → build/Twist-<версія>.dmg (Apple Silicon, macOS 15+).
# Версія — з Info.plist (CFBundleShortVersionString).
set -euo pipefail
cd "$(dirname "$0")/.."

VERSION=$(/usr/libexec/PlistBuddy -c "Print CFBundleShortVersionString" Info.plist)

swift test
./build.sh release

DMG="build/Twist-$VERSION.dmg"
STAGE="$(mktemp -d)/Twist"
mkdir -p "$STAGE"
ditto build/Twist.app "$STAGE/Twist.app"
ln -s /Applications "$STAGE/Applications"   # перетягнути Twist → Applications
rm -f "$DMG"
hdiutil create -volname "Twist $VERSION" -srcfolder "$STAGE" -ov -format UDZO "$DMG" >/dev/null
echo "✅ $DMG ($(du -h "$DMG" | cut -f1))"
