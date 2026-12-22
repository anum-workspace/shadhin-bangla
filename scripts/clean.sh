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
rm -f -- "$BUILD_DIR/.system-phase3-ready"
rm -f -- "$BUILD_DIR/rootfs-packages.txt"
rm -f -- "$BUILD_DIR/rootfs-packages.sha256"
rm -f -- "$BUILD_DIR/rootfs-build-report.txt"
rm -f -- "$BUILD_DIR/system-build-report.txt"
rm -f -- "$BUILD_DIR/.desktop-phase4-ready"
rm -f -- "$BUILD_DIR/desktop-build-report.txt"
rm -f -- "$BUILD_DIR/.branding-phase5-ready"
rm -f -- "$BUILD_DIR/branding-build-report.txt"
rm -f -- "$BUILD_DIR/firefox-policies.json"
rm -f -- "$BUILD_DIR/.installer-phase6-ready"
rm -rf -- "$BUILD_DIR/installer"
rm -f -- "$BUILD_DIR/.iso-phase7-ready"
rm -rf -- "$BUILD_DIR/iso"
rm -rf -- "$BUILD_DIR/test-results"
rm -f -- "$BUILD_DIR/test-report.txt"
rm -f -- "$BUILD_DIR/test-report.txt.sha256"

if [[ -d "$OUTPUT_DIR" ]]; then
  find "$OUTPUT_DIR" -mindepth 1 -maxdepth 1 \
    ! -name .gitkeep -exec rm -rf -- {} +
fi

log "Clean completed."
