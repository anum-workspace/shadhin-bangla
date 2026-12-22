#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/common.sh"

main() {
  log "Starting Shadhin Bangla OS build..."

  load_config
  validate_host
  require_phase1_dependencies
  check_disk_space

  log "Host, configuration, dependencies, and disk space validated."

  "$SCRIPT_DIR/download.sh"
  "$SCRIPT_DIR/configure.sh"
  "$SCRIPT_DIR/build-rootfs.sh"
  "$SCRIPT_DIR/test-rootfs.sh"
  "$SCRIPT_DIR/test-system.sh"
  "$SCRIPT_DIR/build-desktop.sh"
  "$SCRIPT_DIR/test-desktop.sh"
  "$SCRIPT_DIR/build-branding.sh"
  "$SCRIPT_DIR/test-branding.sh"
  "$SCRIPT_DIR/build-installer.sh"
  "$SCRIPT_DIR/test-installer.sh"
  "$SCRIPT_DIR/build-iso.sh"
  "$SCRIPT_DIR/test-iso.sh"

  log "Phase 1 configuration and Phase 2 root filesystem build completed."
  log "Desktop, installer, and ISO stages remain for later phases."
}

main "$@"
