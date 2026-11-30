#!/usr/bin/env bash
# Applies all numbered patches in patches/ cleanly onto an upstream v0.1.13 checkout.
# Usage: scripts/apply-patches.sh [src-dir]
set -euo pipefail
here=$(cd "$(dirname "$0")/.." && pwd)
src=$(cd "${1:-$here/src}" && pwd)

for p in "$here"/patches/*.patch; do
  echo "Applying $(basename "$p")..."
  git -C "$src" apply "$p"
done
echo "Applied all patches cleanly to $src"
