#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/common.sh"

load_config
validate_host
require_phase1_dependencies
check_disk_space
"$SCRIPT_DIR/configure.sh"

for script in "$SCRIPT_DIR"/*.sh; do
  bash -n "$script"
done

for required in \
  README.md CONTRIBUTING.md LICENSE VERSION Makefile \
  docs/architecture.md docs/build-guide.md \
  packages/base.txt packages/desktop.txt packages/browser.txt
do
  [[ -f "$REPO_ROOT/$required" ]] || die "Missing required project file: $required"
done

log "Phase 1 static verification passed."
