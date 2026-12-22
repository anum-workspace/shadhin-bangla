#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/common.sh"

load_config
validate_host

for command in chroot mountpoint mount umount; do
  require_command "$command"
done

[[ -x "$ROOTFS_DIR/usr/bin/dpkg" ]] ||
  die "Root filesystem is not built: $ROOTFS_DIR"

mount_rootfs
trap unmount_rootfs EXIT

run_as_root cp "$REPO_ROOT/system/hostname/hostname" "$ROOTFS_DIR/etc/hostname"
run_as_root cp "$REPO_ROOT/system/hostname/hosts" "$ROOTFS_DIR/etc/hosts"
run_as_root cp "$REPO_ROOT/system/defaults/locale" "$ROOTFS_DIR/etc/default/locale"
run_as_root cp "$REPO_ROOT/system/defaults/grub" "$ROOTFS_DIR/etc/default/grub"
run_as_root cp "$REPO_ROOT/system/security/sudoers-shadhin" \
  "$ROOTFS_DIR/etc/sudoers.d/shadhin"
run_as_root chmod 0440 "$ROOTFS_DIR/etc/sudoers.d/shadhin"

run_as_root mkdir -p \
  "$ROOTFS_DIR/etc/NetworkManager/conf.d" \
  "$ROOTFS_DIR/etc/systemd/system.conf.d" \
  "$ROOTFS_DIR/etc/sudoers.d" \
  "$ROOTFS_DIR/etc/udev/rules.d"
run_as_root cp "$REPO_ROOT/system/network/NetworkManager.conf" \
  "$ROOTFS_DIR/etc/NetworkManager/NetworkManager.conf"
run_as_root cp "$REPO_ROOT/system/network/10-shadhin-wifi-permissions.conf" \
  "$ROOTFS_DIR/etc/NetworkManager/conf.d/10-shadhin.conf"
run_as_root cp "$REPO_ROOT/system/udev/70-shadhin-usb.rules" \
  "$ROOTFS_DIR/etc/udev/rules.d/70-shadhin-usb.rules"

cat > "$BUILD_DIR/locale.gen.phase3" <<EOF
$SYSTEM_LOCALE
$SYSTEM_ADDITIONAL_LOCALES
EOF
run_as_root cp "$BUILD_DIR/locale.gen.phase3" "$ROOTFS_DIR/etc/locale.gen"

run_as_root ln -sfn "/usr/share/zoneinfo/$SYSTEM_TIMEZONE" \
  "$ROOTFS_DIR/etc/localtime"
printf '%s\n' "$SYSTEM_TIMEZONE" > "$BUILD_DIR/timezone.phase3"
run_as_root cp "$BUILD_DIR/timezone.phase3" "$ROOTFS_DIR/etc/timezone"

log "Generating locales and configuring the timezone..."
run_as_root chroot "$ROOTFS_DIR" /usr/sbin/locale-gen
run_as_root chroot "$ROOTFS_DIR" /usr/sbin/update-locale \
  "LANG=$SYSTEM_DEFAULT_LOCALE"

run_as_root chroot "$ROOTFS_DIR" /usr/sbin/systemctl enable NetworkManager.service
run_as_root chroot "$ROOTFS_DIR" /usr/sbin/systemctl disable systemd-networkd.service || true
run_as_root chroot "$ROOTFS_DIR" /usr/sbin/systemctl disable systemd-networkd-wait-online.service || true
run_as_root chroot "$ROOTFS_DIR" /usr/sbin/systemctl enable systemd-resolved.service

log "Generating initramfs for installed kernels..."
run_as_root chroot "$ROOTFS_DIR" /usr/sbin/update-initramfs -u -k all

run_as_root chroot "$ROOTFS_DIR" /usr/bin/dpkg-query \
  -W '-f=${Package}\t${Version}\n' > "$BUILD_DIR/rootfs-packages.txt"
sha256sum "$BUILD_DIR/rootfs-packages.txt" > "$BUILD_DIR/rootfs-packages.sha256"

cat > "$BUILD_DIR/system-build-report.txt" <<EOF
Project: $DISTRO_NAME
Phase: 3 - system, networking, and boot support
Hostname: $SYSTEM_HOSTNAME
Default locale: $SYSTEM_DEFAULT_LOCALE
Timezone: $SYSTEM_TIMEZONE
NetworkManager enabled: $NETWORK_MANAGER
Systemd init: enabled by systemd-sysv
GRUB: grub-pc and grub-efi-amd64 configured
EOF

touch "$BUILD_DIR/.system-phase3-ready"
unmount_rootfs
trap - EXIT
log "Phase 3 system configuration applied to $ROOTFS_DIR"
