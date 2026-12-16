#!/bin/zsh
# Один раз створює self-signed сертифікат «Twist Dev» для підпису збірок.
# Навіщо: macOS прив'язує дозволи (Bluetooth, Accessibility) до підпису. Ad-hoc підпис
# змінюється з кожною збіркою — і система питає дозволи знову. Зі стабільним сертифікатом — один раз.
set -euo pipefail

NAME="Twist Dev"
if security find-identity -p codesigning | grep -q "$NAME"; then
  echo "✅ «$NAME» уже є в keychain"; exit 0
fi

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
OPENSSL=/opt/homebrew/bin/openssl
[[ -x $OPENSSL ]] || OPENSSL=openssl

$OPENSSL req -x509 -newkey rsa:2048 -nodes -days 3650 \
  -subj "/CN=$NAME" \
  -addext "keyUsage=critical,digitalSignature" \
  -addext "extendedKeyUsage=critical,codeSigning" \
  -keyout "$TMP/key.pem" -out "$TMP/cert.pem" 2>/dev/null

# -legacy: keychain macOS не читає нові алгоритми PKCS#12 з OpenSSL 3+
LEGACY=""
$OPENSSL version | grep -q "^OpenSSL [3-9]" && LEGACY="-legacy"
$OPENSSL pkcs12 -export $LEGACY -inkey "$TMP/key.pem" -in "$TMP/cert.pem" \
  -name "$NAME" -out "$TMP/twist.p12" -passout pass:twist

security import "$TMP/twist.p12" -k ~/Library/Keychains/login.keychain-db -P twist -T /usr/bin/codesign
security find-identity -p codesigning | grep "$NAME"
echo "✅ «$NAME» створено. ./build.sh тепер підписує ним."
