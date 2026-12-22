#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/common.sh"

load_config

for command in apt-get cp sha256sum tar; do
  require_command "$command"
done

mkdir -p \
  "$BUILD_DIR/installer/preseed" \
  "$BUILD_DIR/installer/partitioning" \
  "$BUILD_DIR/installer/bootloader" \
  "$BUILD_DIR/installer/scripts" \
  "$BUILD_DIR/installer/simple-cdd-profiles" \
  "$BUILD_DIR/installer/configuration"

for source_dir in preseed partitioning bootloader configuration; do
  cp -a "$REPO_ROOT/installer/$source_dir/." \
    "$BUILD_DIR/installer/$source_dir/"
done
cp -a "$REPO_ROOT/installer/scripts/." \
  "$BUILD_DIR/installer/scripts/"

cat > "$BUILD_DIR/installer/simple-cdd-profiles/shadhin.packages" <<EOF
linux-image-amd64
grub-common
grub-pc-bin
grub-efi-amd64-bin
systemd
systemd-sysv
network-manager
xfce4
xfce4-terminal
thunar
lightdm
firefox-esr
sudo
grub2-common
EOF

cat > "$BUILD_DIR/installer/simple-cdd-profiles/shadhin.description" <<EOF
Shadhin Bangla OS $DISTRO_VERSION - Debian $DEBIAN_RELEASE amd64 installer profile
EOF

cat > "$BUILD_DIR/installer/simple-cdd-profiles/shadhin.preseed" <<EOF
# Referenced by simple-cdd in later ISO assembly.
# The manual-install preseed is stored as the canonical profile.
EOF

cat > "$BUILD_DIR/installer/simple-cdd.conf" <<EOF
DIST="$DEBIAN_RELEASE"
DEBVERSION="$DISTRO_VERSION"
ARCHES="$DEB_ARCH"
profiles="shadhin"
mirror="$DEBIAN_REPOSITORY"
security_mirror="$DEBIAN_SECURITY_REPOSITORY"
all_extras="true"
EOF

cp "$REPO_ROOT/installer/preseed/preseed.cfg" \
  "$BUILD_DIR/installer/simple-cdd-profiles/shadhin.preseed"

find "$BUILD_DIR/installer" -type f -print0 |
  sort -z |
  xargs -0 sha256sum > "$BUILD_DIR/installer/SHA256SUMS"

cat > "$BUILD_DIR/installer/build-report.txt" <<EOF
Project: $DISTRO_NAME
Phase: 6 - Debian Installer customization
Base: Debian $DEBIAN_RELEASE
Architecture: $DEB_ARCH
Installer: $INSTALLER
Partitioning default: $PARTITIONING_MODE
Root filesystem: $TARGET_FILESYSTEM
Bootloader: $BOOTLOADER
Preseed: $BUILD_DIR/installer/preseed/preseed.cfg
Simple-cdd profile: $BUILD_DIR/installer/simple-cdd-profiles
Checksums: $BUILD_DIR/installer/SHA256SUMS
Automatic destructive disk operations: disabled
EOF

touch "$BUILD_DIR/.installer-phase6-ready"
log "Debian Installer customization payload created at $BUILD_DIR/installer"
