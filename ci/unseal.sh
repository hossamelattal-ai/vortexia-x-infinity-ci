#!/usr/bin/env bash
# Decrypts the VORTEXIA source bundle into the workspace.
#
# The public CI repository holds only this CI, the GN args and an encrypted blob. The source is
# decrypted here, on the runner, with VORTEXIA_SRC_KEY from repository secrets, and it never touches
# the repository. The bundle carries its own SHA-256, so a wrong key or a corrupted download fails
# before anything is built.
#
#   VORTEXIA_SRC_KEY=<passphrase> ci/unseal.sh <bundle.enc> <sha256-file> <dest>
set -Eeuo pipefail
BUNDLE=${1:?bundle}
SUMFILE=${2:?sha256 file}
DEST=${3:?destination}
[ -n "${VORTEXIA_SRC_KEY:-}" ] || { echo "VORTEXIA_SRC_KEY is not set" >&2; exit 1; }
[ -f "$BUNDLE" ] || { echo "no bundle at $BUNDLE" >&2; exit 1; }

EXPECTED=$(tr -d '[:space:]' < "$SUMFILE")
ACTUAL=$(sha256sum "$BUNDLE" | cut -d' ' -f1)
if [ "$EXPECTED" != "$ACTUAL" ]; then
  echo "bundle hash mismatch: expected $EXPECTED, got $ACTUAL" >&2
  exit 1
fi

mkdir -p "$DEST"
# openssl (AES-256-CBC, PBKDF2, 200k iterations) is present on every GitHub runner and needs no
# extra install; the key is the only thing that ever leaves Secrets. -pass env: keeps it out of the
# process arguments, where any user on the machine could read it.
openssl enc -d -aes-256-cbc -pbkdf2 -iter 200000 -md sha256 \
  -pass env:VORTEXIA_SRC_KEY -in "$BUNDLE" -out "$DEST/vortexia-src.tar.gz" 2>/dev/null \
  || { rm -f "$DEST/vortexia-src.tar.gz"; echo "decrypt failed: wrong key or truncated bundle" >&2; exit 1; }

mkdir -p "$DEST/vortexia-src"
tar -xzf "$DEST/vortexia-src.tar.gz" -C "$DEST/vortexia-src"
rm -f "$DEST/vortexia-src.tar.gz"
[ -d "$DEST/vortexia-src/vortexia" ] || { echo "bundle did not contain vortexia/" >&2; exit 1; }
echo "source decrypted into $DEST/vortexia-src ($(find "$DEST/vortexia-src" -type f | wc -l) files)"
