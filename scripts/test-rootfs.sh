#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/common.sh"

load_config

if [[ ! -f "$ROOTFS_DIR/.shadhin-rootfs-ready" ]]; then
  log "SKIP: root filesystem validation - $ROOTFS_DIR is not built."
  log "Run 'make rootfs'; it uses Podman on non-Debian amd64 hosts."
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

check "rootfs marker exists" test -f "$ROOTFS_DIR/.shadhin-rootfs-ready"
check "rootfs dpkg exists" test -x "$ROOTFS_DIR/usr/bin/dpkg"
check "rootfs apt exists" test -x "$ROOTFS_DIR/usr/bin/apt-get"
check "systemd init binary exists" bash -c 'test -x "$1/usr/lib/systemd/systemd" || test -x "$1/lib/systemd/systemd"' _ "$ROOTFS_DIR"
check "systemd-sysv is installed" grep -q '^systemd-sysv[[:space:]]' "$BUILD_DIR/rootfs-packages.txt"
check "Linux kernel package is installed" grep -Eq '^linux-image-[^[:space:]]+[[:space:]]' "$BUILD_DIR/rootfs-packages.txt"
check "GRUB common package is installed" grep -q '^grub-common[[:space:]]' "$BUILD_DIR/rootfs-packages.txt"
check "GRUB update tools are installed" grep -q '^grub2-common[[:space:]]' "$BUILD_DIR/rootfs-packages.txt"
check "GRUB PC bin package is installed" grep -q '^grub-pc-bin[[:space:]]' "$BUILD_DIR/rootfs-packages.txt"
check "GRUB EFI bin package is installed" grep -q '^grub-efi-amd64-bin[[:space:]]' "$BUILD_DIR/rootfs-packages.txt"
check "NetworkManager is installed" grep -q '^network-manager[[:space:]]' "$BUILD_DIR/rootfs-packages.txt"
check "ext4 tools are installed" grep -q '^e2fsprogs[[:space:]]' "$BUILD_DIR/rootfs-packages.txt"
check "rootfs package manifest exists" test -s "$BUILD_DIR/rootfs-packages.txt"
check "rootfs package checksum exists" test -s "$BUILD_DIR/rootfs-packages.sha256"
check "rootfs package manifest checksum verifies" bash -c 'cd "$1" && sha256sum --check rootfs-packages.sha256 >/dev/null' _ "$BUILD_DIR"
check "Debian 12 repositories configured" grep -q 'bookworm' "$ROOTFS_DIR/etc/apt/sources.list"
check "no excluded office suite installed" bash -c '! grep -Eq "^libreoffice-(core|common|writer|calc|impress)[[:space:]]" "$1"' _ "$BUILD_DIR/rootfs-packages.txt"

((fail == 0)) || die "One or more root filesystem tests failed."
log "All available root filesystem tests passed."
