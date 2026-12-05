#!/bin/bash
# Applies the macOS fixes in patches/macos/ to the toolkits in deps/ (setup.sh runs it on a Mac).
# They let Xcode 13 (the newest on Big Sur) build the game and work around Intel Mac GPU driver
# bugs. Safe to run again: a patch that is already in place is skipped.
#
#   scripts/macos-patch-deps.sh [DEPS_DIR]
set -e
ROOT=$(cd "$(dirname "$0")/.." && pwd)
DEPS=${1:-$ROOT/deps}
PATCHES=$ROOT/patches/macos

apply() {
  dir=$DEPS/$1
  patch=$PATCHES/$2
  [ -d "$dir" ] || { echo "macos-patch-deps: $dir is missing" >&2; exit 1; }
  if git -C "$dir" apply --reverse --check "$patch" >/dev/null 2>&1; then
    echo "  $2: already applied to $1"
  elif git -C "$dir" apply "$patch"; then
    echo "  $2: applied to $1"
  else
    echo "macos-patch-deps: $2 no longer fits $1. The toolkit has changed; the patch needs updating." >&2
    exit 1
  fi
}

apply N64Recomp N64Recomp.patch
apply N64ModernRuntime N64ModernRuntime.patch
apply N64ModernRuntime/N64Recomp N64Recomp.patch
apply rt64 rt64.patch
apply rt64/src/contrib/plume plume.patch
