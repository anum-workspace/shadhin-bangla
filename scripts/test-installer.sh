#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/common.sh"

load_config

if [[ ! -f "$BUILD_DIR/.installer-phase6-ready" ]]; then
  log "SKIP: installer validation - Phase 6 has not been applied."
  log "Run 'make installer' to prepare the Debian Installer payload."
  exit 0
fi

fail=0
check() {
  local description="$1"
  shift
  if "$@"; then
    printf 'PASS: %s\n' "$description"
  else
    printf 'FAIL: %s\n' "$description" >&2
    fail=1
  fi
}

payload="$BUILD_DIR/installer"
check "installer payload exists" test -d "$payload"
check "preseed exists" test -f "$payload/preseed/preseed.cfg"
check "manual partitioning documentation exists" test -f "$payload/partitioning/manual.md"
check "ext4 partition recipe exists" test -f "$payload/partitioning/recipe-ext4.cfg"
check "GRUB installer configuration exists" test -f "$payload/bootloader/grub.cfg"
check "simple-cdd profile exists" test -f "$payload/simple-cdd-profiles/shadhin.packages"
check "installer checksum manifest exists" test -f "$payload/SHA256SUMS"
check "preseed selects manual regular partitioning" grep -q 'partman-auto/method string regular' "$payload/preseed/preseed.cfg"
check "preseed keeps user installation" grep -q 'passwd/root-login boolean false' "$payload/preseed/preseed.cfg"
check "preseed uses ext4 documentation" grep -q 'filesystem{ ext4 }' "$payload/partitioning/recipe-ext4.cfg"
check "preseed has no automatic disk selection" bash -c '! grep -Eq '"'"'partman-auto/disk|string.*(/dev/|/dev/)'"'"' "$1"' _ "$payload/preseed/preseed.cfg"
check "preseed has no destructive erase command" bash -c '! grep -Eq '"'"'(mkfs|dd)[[:space:]]'"'"' "$1"' _ "$payload/preseed/preseed.cfg"
check "installer package list has XFCE" grep -qx 'xfce4' "$payload/simple-cdd-profiles/shadhin.packages"
check "installer package list has Firefox ESR" grep -qx 'firefox-esr' "$payload/simple-cdd-profiles/shadhin.packages"
check "installer target setup script exists" test -f "$REPO_ROOT/installer/scripts/configure-target.sh"
check "preseed applies Shadhin target configuration" grep -q 'configure-target.sh' "$payload/preseed/preseed.cfg"
check "installer package list includes sudo" grep -qx 'sudo' "$payload/simple-cdd-profiles/shadhin.packages"
check "installer package list has GRUB PC bin" grep -qx 'grub-pc-bin' "$payload/simple-cdd-profiles/shadhin.packages"
check "installer package list has GRUB EFI bin" grep -qx 'grub-efi-amd64-bin' "$payload/simple-cdd-profiles/shadhin.packages"

(($fail == 0)) || die "One or more Phase 6 installer tests failed."
log "All available Phase 6 installer tests passed."
