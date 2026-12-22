#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/common.sh"

load_config

for directory in \
  "$BUILD_DIR/cache" \
  "$BUILD_DIR/rootfs" \
  "$BUILD_DIR/installer" \
  "$BUILD_DIR/iso"
do
  if [[ -d "$directory" ]]; then
    rm -rf -- "$directory"
    log "Removed $directory"
  fi
done

rm -f -- "$BUILD_DIR/shadhin-build.conf"

if [[ -d "$OUTPUT_DIR" ]]; then
  find "$OUTPUT_DIR" -mindepth 1 -maxdepth 1 \
    ! -name .gitkeep -exec rm -rf -- {} +
fi

log "Clean completed."
