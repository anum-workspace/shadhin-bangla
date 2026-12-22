#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/common.sh"

load_config
validate_host
require_phase1_dependencies

for command in debootstrap chroot mount umount; do
  require_command "$command"
done

check_disk_space

MOUNTED=0
cleanup_mounts() {
  if ((MOUNTED == 1)); then
    run_as_root umount -l "$ROOTFS_DIR/dev/pts" 2>/dev/null || true
    run_as_root umount -l "$ROOTFS_DIR/dev" 2>/dev/null || true
    run_as_root umount -l "$ROOTFS_DIR/proc" 2>/dev/null || true
    run_as_root umount -l "$ROOTFS_DIR/sys" 2>/dev/null || true
  fi
}
cleanup_rootfs_build() {
  restore_rootfs_resolver
  cleanup_mounts
}
trap cleanup_rootfs_build EXIT

mkdir -p "$BUILD_DIR" "$CACHE_DIR"
if [[ -e "$ROOTFS_DIR" && ! -f "$ROOTFS_DIR/.shadhin-rootfs-ready" ]]; then
  log "Removing incomplete root filesystem before rebuilding: $ROOTFS_DIR"
  run_as_root rm -rf -- "$ROOTFS_DIR"
fi

mkdir -p "$ROOTFS_DIR"

if [[ ! -x "$ROOTFS_DIR/usr/bin/dpkg" ]]; then
  log "Bootstrapping Debian $DEBIAN_RELEASE for $DEB_ARCH..."
  run_as_root debootstrap \
    --variant=minbase \
    --arch="$DEB_ARCH" \
    --include=ca-certificates,gnupg \
    "$DEBIAN_RELEASE" \
    "$ROOTFS_DIR" \
    "$DEBIAN_REPOSITORY"
fi

cat > "$BUILD_DIR/sources.list" <<EOF
deb $DEBIAN_REPOSITORY $DEBIAN_RELEASE $APT_COMPONENTS
deb $DEBIAN_REPOSITORY ${DEBIAN_RELEASE}-updates $APT_COMPONENTS
deb $DEBIAN_SECURITY_REPOSITORY $DEBIAN_RELEASE-security $APT_COMPONENTS
EOF

run_as_root mkdir -p \
  "$ROOTFS_DIR/etc/apt" \
  "$ROOTFS_DIR/run" \
  "$ROOTFS_DIR/var/cache/apt/archives/partial"

run_as_root cp "$BUILD_DIR/sources.list" "$ROOTFS_DIR/etc/apt/sources.list"
run_as_root mkdir -p "$ROOTFS_DIR/proc" "$ROOTFS_DIR/sys" "$ROOTFS_DIR/dev" "$ROOTFS_DIR/dev/pts"
run_as_root mount -t proc proc "$ROOTFS_DIR/proc"
run_as_root mount -t sysfs sysfs "$ROOTFS_DIR/sys"
run_as_root mount --rbind /dev "$ROOTFS_DIR/dev"
run_as_root mount --make-rslave "$ROOTFS_DIR/dev"
run_as_root mount -t devpts devpts "$ROOTFS_DIR/dev/pts"
MOUNTED=1
prepare_rootfs_resolver

package_args=()
append_packages() {
  local list="$1"
  local line
  while IFS= read -r line || [[ -n "$line" ]]; do
    line="${line%%#*}"
    line="$(printf '%s' "$line" | xargs)"
    [[ -z "$line" ]] && continue
    package_args+=("$line")
  done < "$REPO_ROOT/packages/$list.txt"
}

append_packages base
append_packages networking
append_packages edge

if [[ "${INCLUDE_FIRMWARE,,}" == "true" ]]; then
  append_packages firmware
fi

log "Updating package metadata inside the root filesystem..."
run_as_root chroot "$ROOTFS_DIR" /usr/bin/env \
  DEBIAN_FRONTEND=noninteractive apt-get update

log "Installing ${#package_args[@]} configured base and networking packages..."
run_as_root chroot "$ROOTFS_DIR" /usr/bin/env \
  DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
  "${package_args[@]}"

run_as_root chroot "$ROOTFS_DIR" /usr/bin/env \
  DEBIAN_FRONTEND=noninteractive apt-get clean

"$SCRIPT_DIR/configure-system.sh"

run_as_root chroot "$ROOTFS_DIR" /usr/bin/dpkg-query \
  -W '-f=${Package}\t${Version}\n' > "$BUILD_DIR/rootfs-packages.txt"

run_as_root touch "$ROOTFS_DIR/.shadhin-rootfs-ready"
cleanup_mounts
MOUNTED=0
restore_rootfs_resolver
trap - EXIT

(
  cd "$BUILD_DIR"
  sha256sum rootfs-packages.txt > rootfs-packages.sha256
)
cat > "$BUILD_DIR/rootfs-build-report.txt" <<EOF
Project: $DISTRO_NAME
Phase: 2 - minimal root filesystem
Debian release: $DEBIAN_RELEASE
Architecture: $DEB_ARCH
Root filesystem: build/rootfs
Packages: build/rootfs-packages.txt
Package checksum: build/rootfs-packages.sha256
Firmware included: ${INCLUDE_FIRMWARE,,}
EOF
log "Minimal root filesystem created at $ROOTFS_DIR"
