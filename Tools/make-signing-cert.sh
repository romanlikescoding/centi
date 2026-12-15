#!/bin/zsh
# Creates a self-signed code-signing identity "centi Local Signing" in the login keychain,
# so rebuilt copies of centi keep the same signature and macOS keeps its Accessibility permission.
# Local use only: other Macs won't trust this certificate (publishing needs an Apple Developer ID).
set -euo pipefail
NAME="centi Local Signing"
KEYCHAIN=~/Library/Keychains/login.keychain-db

if security find-identity -p codesigning | grep -q "\"$NAME\""; then
  print "Identity \"$NAME\" already exists."
  exit 0
fi

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
cat > "$TMP/cert.cnf" <<EOF
[req]
distinguished_name = dn
x509_extensions = ext
prompt = no
[dn]
CN = $NAME
[ext]
basicConstraints = critical, CA:false
keyUsage = critical, digitalSignature
extendedKeyUsage = critical, codeSigning
EOF

openssl req -x509 -newkey rsa:2048 -nodes -days 3650 -config "$TMP/cert.cnf" \
  -keyout "$TMP/key.pem" -out "$TMP/cert.pem" 2>/dev/null
# A throwaway password: macOS refuses to import a .p12 with an empty one.
PASS=$(openssl rand -hex 16)
openssl pkcs12 -export -inkey "$TMP/key.pem" -in "$TMP/cert.pem" -name "$NAME" \
  -out "$TMP/identity.p12" -passout "pass:$PASS"

security import "$TMP/identity.p12" -k "$KEYCHAIN" -P "$PASS" -T /usr/bin/codesign
print "Trusting the certificate for code signing (macOS will ask for your login password)..."
security add-trusted-cert -r trustRoot -p codeSign -k "$KEYCHAIN" "$TMP/cert.pem"

security find-identity -v -p codesigning | grep "\"$NAME\""
