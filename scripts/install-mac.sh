#!/usr/bin/env bash
# Installs or updates T3 Ava on macOS (Apple Silicon) from the private GitHub release.
# Downloads via gh CLI, verifies SHA-256 against SHA256SUMS.txt, installs into
# /Applications/T3 Ava.app, and clears macOS quarantine so Gatekeeper does not block launch.
#
# Usage:
#   ./scripts/install-mac.sh              # installs the latest release
#   ./scripts/install-mac.sh v0.1.13-ava.7
set -euo pipefail

REPO="${T3_AVA_REPO:-avaroad-bot/t3-ava}"
TAG="${1:-}"
APP_DEST="/Applications/T3 Ava.app"

if [ "$(uname -s)" != "Darwin" ]; then
  echo "This installer is for macOS only." >&2
  exit 1
fi
if [ "$(uname -m)" != "arm64" ]; then
  echo "Warning: T3 Ava builds are Apple Silicon (arm64); detected $(uname -m)." >&2
fi
if ! command -v gh >/dev/null 2>&1; then
  echo "GitHub CLI (gh) is required. Install it first: brew install gh && gh auth login" >&2
  exit 1
fi
if ! gh auth status >/dev/null 2>&1; then
  echo "GitHub CLI is not signed in. Run: gh auth login" >&2
  exit 1
fi

TMP_DIR=$(mktemp -d "${TMPDIR:-/tmp}/t3-ava-install.XXXXXX")
MOUNT_DIR="$TMP_DIR/mnt"
mkdir -p "$MOUNT_DIR"

cleanup() {
  if mount | grep -q "on $MOUNT_DIR "; then
    hdiutil detach "$MOUNT_DIR" -quiet || hdiutil detach "$MOUNT_DIR" -force -quiet || true
  fi
  rm -rf "$TMP_DIR"
}
trap cleanup EXIT

echo "Downloading T3 Ava release from $REPO${TAG:+ ($TAG)}..."
if [ -n "$TAG" ]; then
  gh release download "$TAG" --repo "$REPO" --dir "$TMP_DIR" \
    --pattern "T3-Ava-*-arm64.dmg" --pattern "SHA256SUMS.txt"
else
  gh release download --repo "$REPO" --dir "$TMP_DIR" \
    --pattern "T3-Ava-*-arm64.dmg" --pattern "SHA256SUMS.txt"
fi

DMG_PATH=$(find "$TMP_DIR" -maxdepth 1 -name 'T3-Ava-*-arm64.dmg' | head -n 1)
if [ -z "$DMG_PATH" ] || [ ! -f "$DMG_PATH" ]; then
  echo "Could not find downloaded DMG in $TMP_DIR." >&2
  exit 1
fi
DMG_NAME=$(basename "$DMG_PATH")

if [ -f "$TMP_DIR/SHA256SUMS.txt" ]; then
  echo "Verifying SHA-256 checksum for $DMG_NAME..."
  (
    cd "$TMP_DIR"
    grep "  ${DMG_NAME}\$" SHA256SUMS.txt | shasum -a 256 -c -
  )
else
  echo "Missing SHA256SUMS.txt in release; aborting for safety." >&2
  exit 1
fi

if pgrep -x "T3 Ava" >/dev/null 2>&1; then
  echo "Closing running T3 Ava..."
  osascript -e 'tell application "T3 Ava" to quit' >/dev/null 2>&1 || true
  for _ in 1 2 3 4 5; do
    pgrep -x "T3 Ava" >/dev/null 2>&1 || break
    sleep 1
  done
fi

echo "Mounting $DMG_NAME..."
hdiutil attach -nobrowse -readonly -mountpoint "$MOUNT_DIR" "$DMG_PATH" -quiet

if [ ! -d "$MOUNT_DIR/T3 Ava.app" ]; then
  echo "T3 Ava.app not found inside $DMG_NAME." >&2
  exit 1
fi

echo "Installing to $APP_DEST..."
rm -rf "$APP_DEST"
ditto "$MOUNT_DIR/T3 Ava.app" "$APP_DEST"
xattr -cr "$APP_DEST"

echo "Done. Open T3 Ava from Applications or run: open -a \"T3 Ava\""
