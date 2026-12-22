#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/common.sh"

load_config

if [[ ! -f "$BUILD_DIR/.system-phase3-ready" ]]; then
  log "SKIP: system validation - Phase 3 has not been applied."
  log "Run 'make system'; it uses Podman when needed after the rootfs is built."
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

check "hostname configured" grep -qx "$SYSTEM_HOSTNAME" "$ROOTFS_DIR/etc/hostname"
check "hosts file configured" grep -q "127.0.1.1[[:space:]]*$SYSTEM_HOSTNAME" "$ROOTFS_DIR/etc/hosts"
check "timezone configured" grep -qx "$SYSTEM_TIMEZONE" "$ROOTFS_DIR/etc/timezone"
check "locale generated configuration exists" grep -q "$SYSTEM_DEFAULT_LOCALE" "$ROOTFS_DIR/etc/default/locale"
check "locale list exists" grep -q 'UTF-8' "$ROOTFS_DIR/etc/locale.gen"
check "NetworkManager configuration exists" test -f "$ROOTFS_DIR/etc/NetworkManager/NetworkManager.conf"
check "sudo rule exists" test -f "$ROOTFS_DIR/etc/sudoers.d/shadhin"
check "USB udev rule exists" test -f "$ROOTFS_DIR/etc/udev/rules.d/70-shadhin-usb.rules"
check "GRUB defaults exist" grep -q 'Shadhin Bangla OS' "$ROOTFS_DIR/etc/default/grub"
check "initramfs tools installed" grep -q '^initramfs-tools[[:space:]]' "$BUILD_DIR/rootfs-packages.txt"
check "kernel package installed" grep -Eq '^linux-image-[^[:space:]]+[[:space:]]' "$BUILD_DIR/rootfs-packages.txt"
check "GRUB PC bin installed" grep -q '^grub-pc-bin[[:space:]]' "$BUILD_DIR/rootfs-packages.txt"
check "GRUB EFI bin installed" grep -q '^grub-efi-amd64-bin[[:space:]]' "$BUILD_DIR/rootfs-packages.txt"
check "GRUB update tools installed" grep -q '^grub2-common[[:space:]]' "$BUILD_DIR/rootfs-packages.txt"
check "network manager installed" grep -q '^network-manager[[:space:]]' "$BUILD_DIR/rootfs-packages.txt"

((fail == 0)) || die "One or more Phase 3 system tests failed."
log "All available Phase 3 system tests passed."
