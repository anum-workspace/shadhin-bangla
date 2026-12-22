#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/common.sh"

load_config
validate_host

[[ -x "$ROOTFS_DIR/usr/bin/dpkg" ]] ||
  die "Root filesystem is not built: $ROOTFS_DIR"

for command in chroot mountpoint mount umount; do
  require_command "$command"
done

mount_rootfs
prepare_rootfs_resolver
cleanup_desktop_build() {
  restore_rootfs_resolver
  unmount_rootfs
}
trap cleanup_desktop_build EXIT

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

append_packages desktop

log "Installing XFCE4 desktop packages..."
run_as_root chroot "$ROOTFS_DIR" /usr/bin/env \
  DEBIAN_FRONTEND=noninteractive apt-get update
run_as_root chroot "$ROOTFS_DIR" /usr/bin/env \
  DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
  "${package_args[@]}"

run_as_root mkdir -p \
  "$ROOTFS_DIR/etc/xdg/xfce4/xfconf/xfce-perchannel-xml" \
  "$ROOTFS_DIR/etc/skel/.config/xfce4/xfconf/xfce-perchannel-xml" \
  "$ROOTFS_DIR/etc/skel/.config/autostart" \
  "$ROOTFS_DIR/etc/skel/Desktop" \
  "$ROOTFS_DIR/etc/lightdm/lightdm.conf.d" \
  "$ROOTFS_DIR/usr/local/bin"

for channel in xfce4-panel xsettings xfce4-desktop thunar xfwm4 xfce4-keyboard-shortcuts; do
  case "$channel" in
    xfce4-panel) source_file="$REPO_ROOT/desktop/xfce/panel/$channel.xml" ;;
    xfwm4) source_file="$REPO_ROOT/desktop/xfce/window-manager/$channel.xml" ;;
    *) source_file="$REPO_ROOT/desktop/xfce/settings/$channel.xml" ;;
  esac
  run_as_root cp "$source_file" \
    "$ROOTFS_DIR/etc/xdg/xfce4/xfconf/xfce-perchannel-xml/$channel.xml"
  run_as_root cp "$source_file" \
    "$ROOTFS_DIR/etc/skel/.config/xfce4/xfconf/xfce-perchannel-xml/$channel.xml"
done

run_as_root cp "$REPO_ROOT/scripts/apply-desktop-settings.sh" \
  "$ROOTFS_DIR/usr/local/bin/shadhin-desktop-settings"
run_as_root chmod 0755 "$ROOTFS_DIR/usr/local/bin/shadhin-desktop-settings"
run_as_root cp "$REPO_ROOT/desktop/autostart/shadhin-desktop-settings.desktop" \
  "$ROOTFS_DIR/etc/skel/.config/autostart/shadhin-desktop-settings.desktop"

run_as_root cp "$REPO_ROOT/desktop/lightdm/50-shadhin.conf" \
  "$ROOTFS_DIR/etc/lightdm/lightdm.conf.d/50-shadhin.conf"

run_as_root cp "$REPO_ROOT/desktop/xfce/shortcuts/thunar.desktop" \
  "$ROOTFS_DIR/etc/skel/Desktop/thunar.desktop"
run_as_root cp "$REPO_ROOT/desktop/xfce/shortcuts/xfce4-terminal.desktop" \
  "$ROOTFS_DIR/etc/skel/Desktop/xfce4-terminal.desktop"
run_as_root chmod 0755 \
  "$ROOTFS_DIR/etc/skel/Desktop/thunar.desktop" \
  "$ROOTFS_DIR/etc/skel/Desktop/xfce4-terminal.desktop"

run_as_root chroot "$ROOTFS_DIR" /usr/bin/systemctl set-default graphical.target
run_as_root chroot "$ROOTFS_DIR" /usr/bin/systemctl enable lightdm.service

run_as_root chroot "$ROOTFS_DIR" /usr/bin/dpkg-query \
  -W '-f=${Package}\t${Version}\n' > "$BUILD_DIR/rootfs-packages.txt"
(
  cd "$BUILD_DIR"
  sha256sum rootfs-packages.txt > rootfs-packages.sha256
)
touch "$BUILD_DIR/.desktop-phase4-ready"

cat > "$BUILD_DIR/desktop-build-report.txt" <<EOF
Project: $DISTRO_NAME
Phase: 4 - XFCE4 Windows 10-inspired desktop
Display server: $DISPLAY_SERVER
Display manager: $DISPLAY_MANAGER
Desktop environment: $DESKTOP_ENVIRONMENT
Panel layout: $PANEL_LAYOUT
Panel height: $PANEL_HEIGHT
EOF

unmount_rootfs
restore_rootfs_resolver
trap - EXIT
log "Phase 4 XFCE desktop configuration applied to $ROOTFS_DIR"
