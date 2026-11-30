#!/usr/bin/env bash
# Applies our custom emerald AV icon set (assets/icon/) onto a T3 source tree so
# macOS .icns/.png, in-app T3AppIcon, and web favicons all use the T3 Ava icon.
# Usage: scripts/apply-icon.sh <src-dir>
set -euo pipefail
here=$(cd "$(dirname "$0")/.." && pwd)
src=$(cd "${1:-$here/src}" && pwd)
icons="$here/assets/icon"

for f in ava-emerald-macos-1024.png ava-emerald-web-1024.png apple-touch-icon.png \
         favicon-16x16.png favicon-32x32.png favicon.ico icon-192.png icon-512.png; do
  [ -f "$icons/$f" ] || { echo "missing icon asset: $icons/$f" >&2; exit 1; }
done

# Production desktop + mobile + web source assets (used by build-desktop-artifact.ts and T3AppIcon.tsx)
cp "$icons/ava-emerald-macos-1024.png" "$src/assets/prod/black-macos-1024.png"
cp "$icons/ava-emerald-web-1024.png"   "$src/assets/prod/black-universal-1024.png"
cp "$icons/ava-emerald-web-1024.png"   "$src/assets/prod/black-ios-1024.png"
cp "$icons/favicon.ico"                "$src/assets/prod/t3-black-web-favicon.ico"
cp "$icons/favicon-16x16.png"          "$src/assets/prod/t3-black-web-favicon-16x16.png"
cp "$icons/favicon-32x32.png"          "$src/assets/prod/t3-black-web-favicon-32x32.png"
cp "$icons/apple-touch-icon.png"       "$src/assets/prod/t3-black-web-apple-touch-180.png"
cp "$icons/icon-192.png"               "$src/assets/prod/t3-black-web-icon-192x192.png"
cp "$icons/icon-512.png"               "$src/assets/prod/t3-black-web-icon-512x512.png"

# Also override dev web assets so `apps/server/scripts/cli.ts build` (which defaults to dev web icons)
# bundles the emerald AV favicon for browser access.
cp "$icons/ava-emerald-macos-1024.png" "$src/assets/dev/blueprint-macos-1024.png"
cp "$icons/ava-emerald-web-1024.png"   "$src/assets/dev/blueprint-universal-1024.png"
cp "$icons/favicon.ico"                "$src/assets/dev/blueprint-web-favicon.ico"
cp "$icons/favicon-16x16.png"          "$src/assets/dev/blueprint-web-favicon-16x16.png"
cp "$icons/favicon-32x32.png"          "$src/assets/dev/blueprint-web-favicon-32x32.png"
cp "$icons/apple-touch-icon.png"       "$src/assets/dev/blueprint-web-apple-touch-180.png"
cp "$icons/icon-192.png"               "$src/assets/dev/blueprint-web-icon-192x192.png"
cp "$icons/icon-512.png"               "$src/assets/dev/blueprint-web-icon-512x512.png"

# Web public directory (direct static serving)
cp "$icons/favicon.ico"                "$src/apps/web/public/favicon.ico"
cp "$icons/favicon-16x16.png"          "$src/apps/web/public/favicon-16x16.png"
cp "$icons/favicon-32x32.png"          "$src/apps/web/public/favicon-32x32.png"
cp "$icons/apple-touch-icon.png"       "$src/apps/web/public/apple-touch-icon.png"
cp "$icons/icon-192.png"               "$src/apps/web/public/icon-192x192.png"
cp "$icons/icon-512.png"               "$src/apps/web/public/icon-512x512.png"

echo "Applied T3 Ava emerald icon set to $src"
