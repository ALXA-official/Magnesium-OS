#!/bin/sh
# Build a clean Magnesium OS live ISO from the committed recipe.
set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
REPO_ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/../.." && pwd)
SOURCE_DIR="$REPO_ROOT/build/live-build"
WORK_DIR="$SOURCE_DIR/work"

if ! command -v lb >/dev/null 2>&1; then
  echo "error: live-build is not installed." >&2
  echo "On Debian 13, run: sudo apt update && sudo apt install live-build" >&2
  exit 1
fi

if [ "$(id -u)" -ne 0 ]; then
  echo "error: live-build must run as root." >&2
  echo "Run: sudo $0" >&2
  exit 1
fi

# This is the only directory the script removes. The source recipe is
# copied into it so generated configuration never dirties the Git tree.
case "$WORK_DIR" in
  "$REPO_ROOT"/build/live-build/work) ;;
  *)
    echo "error: refusing to clean an unexpected directory: $WORK_DIR" >&2
    exit 1
    ;;
esac

rm -rf "$WORK_DIR"
mkdir -p "$WORK_DIR"
cp -R "$SOURCE_DIR/auto" "$WORK_DIR/auto"
cp -R "$SOURCE_DIR/config" "$WORK_DIR/config"

cd "$WORK_DIR"
lb config
lb build

ISO=$(find "$WORK_DIR" -maxdepth 1 -type f -name '*.iso' -print -quit)
if [ -z "$ISO" ]; then
  echo "error: build finished but no ISO was found in $WORK_DIR" >&2
  exit 1
fi

printf '\nBuild complete.\nISO: %s\n' "$ISO"
