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

  log "Phase 1 build preparation completed."
  log "Root filesystem, desktop, installer, and ISO stages remain for later phases."
}

main "$@"
