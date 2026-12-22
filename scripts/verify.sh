#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/common.sh"

load_config
"$SCRIPT_DIR/configure.sh"

require_command bash
require_command git

for script in "$SCRIPT_DIR"/*.sh; do
  bash -n "$script"
done

for script in "$REPO_ROOT"/installer/scripts/*.sh "$REPO_ROOT"/tests/build/*.sh; do
  bash -n "$script"
done

for required in \
  README.md CONTRIBUTING.md LICENSE VERSION Makefile \
  docs/architecture.md docs/build-guide.md \
  packages/base.txt packages/desktop.txt packages/browser.txt
do
  [[ -f "$REPO_ROOT/$required" ]] || die "Missing required project file: $required"
done

if command -v python3 >/dev/null 2>&1; then
  while IFS= read -r xml_file; do
    python3 -c 'import sys, xml.etree.ElementTree as ET; ET.parse(sys.argv[1])' "$xml_file"
  done < <(find "$REPO_ROOT/desktop" -type f -name '*.xml' -print)
fi

log "Host-independent static verification passed."
