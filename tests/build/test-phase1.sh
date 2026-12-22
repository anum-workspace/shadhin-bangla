#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
source "$SCRIPT_DIR/scripts/common.sh"

load_config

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

check "repository configuration exists" test -f "$REPO_ROOT/config/distro.conf"
check "amd64 is configured" grep -qx 'DEB_ARCH="amd64"' "$REPO_ROOT/config/architecture.conf"
check "Bookworm is configured" grep -qx 'DEBIAN_RELEASE="bookworm"' "$REPO_ROOT/config/release.conf"
check "XFCE is configured" grep -qx 'DESKTOP_ENVIRONMENT="xfce"' "$REPO_ROOT/config/desktop.conf"
check "base package list exists" test -s "$REPO_ROOT/packages/base.txt"
check "desktop package list exists" test -s "$REPO_ROOT/packages/desktop.txt"
check "browser package list exists" test -s "$REPO_ROOT/packages/browser.txt"
check "XFCE terminal is selected" grep -qx 'xfce4-terminal' "$REPO_ROOT/packages/desktop.txt"
check "Thunar is selected" grep -qx 'thunar' "$REPO_ROOT/packages/desktop.txt"
check "Firefox ESR is selected" grep -qx 'firefox-esr' "$REPO_ROOT/packages/browser.txt"
check "LibreOffice is excluded" grep -qx 'libreoffice-core' "$REPO_ROOT/packages/excluded.txt"
check "system configuration exists" test -f "$REPO_ROOT/config/system.conf"
check "hostname source exists" test -f "$REPO_ROOT/system/hostname/hostname"
check "NetworkManager source exists" test -f "$REPO_ROOT/system/network/NetworkManager.conf"
check "sudo policy source exists" test -f "$REPO_ROOT/system/security/sudoers-shadhin"
check "GRUB defaults source exists" test -f "$REPO_ROOT/system/defaults/grub"
check "desktop configuration exists" test -f "$REPO_ROOT/config/desktop.conf"
check "XFCE panel configuration exists" test -f "$REPO_ROOT/desktop/xfce/panel/xfce4-panel.xml"
check "XFCE window manager configuration exists" test -f "$REPO_ROOT/desktop/xfce/window-manager/xfwm4.xml"
check "desktop settings helper exists" test -f "$REPO_ROOT/scripts/apply-desktop-settings.sh"
check "Firefox ESR package list exists" test -f "$REPO_ROOT/packages/browser.txt"
check "Firefox ESR is selected" grep -qx 'firefox-esr' "$REPO_ROOT/packages/browser.txt"
check "branding logo exists" test -f "$REPO_ROOT/branding/logo/shadhin-bangla-os.svg"
check "branding wallpaper exists" test -f "$REPO_ROOT/branding/wallpaper/shadhin-bangla-os.svg"
check "installer target setup script exists" test -f "$REPO_ROOT/installer/scripts/configure-target.sh"
check "QEMU ISO runner exists" test -x "$REPO_ROOT/scripts/run-iso.sh"
check "QEMU installer disk is configurable" grep -qx 'QEMU_DISK_SIZE_GB="32"' "$REPO_ROOT/config/build.conf"

for script in "$REPO_ROOT"/scripts/*.sh; do
  check "Bash syntax: $(basename "$script")" bash -n "$script"
done

((fail == 0)) || die "One or more Phase 1 tests failed."
log "All Phase 1 tests passed."
