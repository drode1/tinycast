#!/bin/bash
# Create the fork's release signing identity once, on your Mac, and hand it to the Fork release
# workflow as two GitHub secrets. A stable identity is what lets macOS keep the Accessibility grant
# from one release to the next; ad-hoc signing changes the app's identity on every build.
#
# Usage: ./Scripts/fork-create-signing-identity.sh [owner/repo]   (default: drode1/tinycast)
# Needs the GitHub CLI signed in to the repo's owner: brew install gh && gh auth login
set -euo pipefail

REPO="${1:-drode1/tinycast}"
NAME="Tinycast Fork drode1"
KEYCHAIN="$HOME/Library/Keychains/login.keychain-db"

command -v gh >/dev/null || { echo "Install the GitHub CLI first: brew install gh" >&2; exit 1; }
gh auth status >/dev/null || { echo "Sign in first: gh auth login" >&2; exit 1; }

if security find-certificate -c "$NAME" "$KEYCHAIN" >/dev/null 2>&1; then
    echo "\"$NAME\" is already in your login keychain. Reusing it would need its .p12;" >&2
    echo "export it from Keychain Access (My Certificates) instead of making a second one." >&2
    exit 1
fi

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
PASS="$(openssl rand -base64 24)"

# Ten years, code signing only. The private key never leaves this Mac except as the secret.
openssl req -x509 -newkey rsa:2048 -nodes -days 3650 \
    -keyout "$WORK/key.pem" -out "$WORK/cert.pem" \
    -subj "/CN=$NAME" \
    -addext "basicConstraints=critical,CA:false" \
    -addext "keyUsage=critical,digitalSignature" \
    -addext "extendedKeyUsage=critical,codeSigning"

# 3DES and SHA-1 MAC: the .p12 format `security import` reads on every macOS version.
openssl pkcs12 -export -inkey "$WORK/key.pem" -in "$WORK/cert.pem" -name "$NAME" \
    -keypbe PBE-SHA1-3DES -certpbe PBE-SHA1-3DES -macalg sha1 \
    -out "$WORK/identity.p12" -passout "pass:$PASS"

# The backup lives in your login keychain: Keychain Access can export it again if a secret is lost.
security import "$WORK/identity.p12" -k "$KEYCHAIN" -P "$PASS" -T /usr/bin/codesign >/dev/null

base64 < "$WORK/identity.p12" | gh secret set FORK_SIGNING_P12_BASE64 --repo "$REPO"
printf '%s' "$PASS" | gh secret set FORK_SIGNING_P12_PASSWORD --repo "$REPO"

echo "Done: \"$NAME\" is in your login keychain and in $REPO's Actions secrets."
echo "The next Fork release run signs with it."
