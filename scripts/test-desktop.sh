#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/common.sh"

load_config

if [[ ! -f "$BUILD_DIR/.desktop-phase4-ready" ]]; then
  log "SKIP: desktop validation - Phase 4 has not been applied."
  log "Run 'make desktop'; it uses Podman when needed after the rootfs is built."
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

check "xfce4 package installed" grep -q '^xfce4[[:space:]]' "$BUILD_DIR/rootfs-packages.txt"
check "xfce4-panel package installed" grep -q '^xfce4-panel[[:space:]]' "$BUILD_DIR/rootfs-packages.txt"
check "xfce4-terminal package installed" grep -q '^xfce4-terminal[[:space:]]' "$BUILD_DIR/rootfs-packages.txt"
check "thunar package installed" grep -q '^thunar[[:space:]]' "$BUILD_DIR/rootfs-packages.txt"
check "xfwm4 package installed" grep -q '^xfwm4[[:space:]]' "$BUILD_DIR/rootfs-packages.txt"
check "LightDM package installed" grep -q '^lightdm[[:space:]]' "$BUILD_DIR/rootfs-packages.txt"
check "Xorg package installed" grep -q '^xorg[[:space:]]' "$BUILD_DIR/rootfs-packages.txt"
check "panel XML installed" test -f "$ROOTFS_DIR/etc/xdg/xfce4/xfconf/xfce-perchannel-xml/xfce4-panel.xml"
check "panel uses bottom position" grep -q 'p=10' "$ROOTFS_DIR/etc/xdg/xfce4/xfconf/xfce-perchannel-xml/xfce4-panel.xml"
check "Whisker menu configured" grep -q 'whiskermenu' "$ROOTFS_DIR/etc/xdg/xfce4/xfconf/xfce-perchannel-xml/xfce4-panel.xml"
check "LightDM selects XFCE" grep -q 'user-session=xfce' "$ROOTFS_DIR/etc/lightdm/lightdm.conf.d/50-shadhin.conf"
check "skel panel settings exist" test -f "$ROOTFS_DIR/etc/skel/.config/xfce4/xfconf/xfce-perchannel-xml/xfce4-panel.xml"
check "desktop settings helper installed" test -x "$ROOTFS_DIR/usr/local/bin/shadhin-desktop-settings"
check "terminal desktop shortcut exists" test -f "$ROOTFS_DIR/etc/skel/Desktop/xfce4-terminal.desktop"
check "Thunar desktop shortcut exists" test -f "$ROOTFS_DIR/etc/skel/Desktop/thunar.desktop"

((fail == 0)) || die "One or more Phase 4 desktop tests failed."
log "All available Phase 4 desktop tests passed."
