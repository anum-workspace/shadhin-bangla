#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/common.sh"

load_config

if [[ ! -f "$BUILD_DIR/.branding-phase5-ready" ]]; then
  log "SKIP: branding validation - Phase 5 has not been applied."
  log "Run 'make branding'; it uses Podman when needed after the desktop is built."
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

check "Firefox ESR installed" grep -q '^firefox-esr[[:space:]]' "$BUILD_DIR/rootfs-packages.txt"
check "target os-release exists" grep -q 'Shadhin Bangla OS' "$ROOTFS_DIR/usr/lib/os-release"
check "target issue exists" grep -q 'Shadhin Bangla OS' "$ROOTFS_DIR/etc/issue"
check "wallpaper exists" test -f "$ROOTFS_DIR/usr/share/backgrounds/shadhin-bangla-os.svg"
check "logo exists" test -f "$ROOTFS_DIR/usr/share/icons/hicolor/scalable/apps/shadhin-bangla-os.svg"
check "Firefox policy exists" test -f "$ROOTFS_DIR/etc/firefox/policies/policies.json"
check "Firefox policy disables telemetry" grep -q '"DisableTelemetry": true' "$ROOTFS_DIR/etc/firefox/policies/policies.json"
check "browser desktop shortcut exists" test -f "$ROOTFS_DIR/etc/skel/Desktop/firefox-esr.desktop"
check "GRUB branding fragment exists" test -f "$ROOTFS_DIR/etc/grub.d/09_shadhin-bangla-os"
check "XFCE wallpaper default exists" grep -q 'shadhin-bangla-os.svg' "$ROOTFS_DIR/etc/xdg/xfce4/xfconf/xfce-perchannel-xml/xfce4-desktop.xml"

((fail == 0)) || die "One or more Phase 5 branding tests failed."
log "All available Phase 5 branding tests passed."
