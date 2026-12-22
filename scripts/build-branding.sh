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
trap unmount_rootfs EXIT

package_args=()
while IFS= read -r line || [[ -n "$line" ]]; do
  line="${line%%#*}"
  line="$(printf '%s' "$line" | xargs)"
  [[ -z "$line" ]] && continue
  package_args+=("$line")
done < "$REPO_ROOT/packages/browser.txt"

log "Installing Firefox ESR..."
run_as_root chroot "$ROOTFS_DIR" /usr/bin/env \
  DEBIAN_FRONTEND=noninteractive apt-get update
run_as_root chroot "$ROOTFS_DIR" /usr/bin/env \
  DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
  "${package_args[@]}"

run_as_root mkdir -p \
  "$ROOTFS_DIR/usr/share/backgrounds" \
  "$ROOTFS_DIR/usr/share/icons/hicolor/scalable/apps" \
  "$ROOTFS_DIR/usr/share/pixmaps" \
  "$ROOTFS_DIR/etc/firefox/policies" \
  "$ROOTFS_DIR/etc/grub.d" \
  "$ROOTFS_DIR/etc/skel/Desktop"

run_as_root cp "$REPO_ROOT/branding/wallpaper/shadhin-bangla-os.svg" \
  "$ROOTFS_DIR/usr/share/backgrounds/shadhin-bangla-os.svg"
run_as_root cp "$REPO_ROOT/branding/logo/shadhin-bangla-os.svg" \
  "$ROOTFS_DIR/usr/share/icons/hicolor/scalable/apps/shadhin-bangla-os.svg"
run_as_root cp "$REPO_ROOT/branding/logo/shadhin-bangla-os.svg" \
  "$ROOTFS_DIR/usr/share/pixmaps/shadhin-bangla-os.svg"
run_as_root cp "$REPO_ROOT/branding/boot/os-release" \
  "$ROOTFS_DIR/usr/lib/os-release"
run_as_root cp "$REPO_ROOT/branding/boot/issue" \
  "$ROOTFS_DIR/etc/issue"
run_as_root cp "$REPO_ROOT/branding/boot/issue.net" \
  "$ROOTFS_DIR/etc/issue.net"
run_as_root cp "$REPO_ROOT/branding/installer/firefox.desktop" \
  "$ROOTFS_DIR/etc/skel/Desktop/firefox-esr.desktop"
run_as_root cp "$REPO_ROOT/branding/installer/firefox.desktop" \
  "$ROOTFS_DIR/usr/share/applications/shadhin-firefox.desktop"
run_as_root chmod 0755 \
  "$ROOTFS_DIR/etc/skel/Desktop/firefox-esr.desktop"

cat > "$BUILD_DIR/firefox-policies.json" <<'EOF'
{
  "policies": {
    "DisableTelemetry": true,
    "DisableFirefoxStudies": true,
    "DisablePocket": true,
    "DontCheckDefaultBrowser": true,
    "OfferToSaveLogins": false
  }
}
EOF
run_as_root cp "$BUILD_DIR/firefox-policies.json" \
  "$ROOTFS_DIR/etc/firefox/policies/policies.json"

run_as_root cp "$REPO_ROOT/branding/grub/shadhin-bangla-os-grub.cfg" \
  "$ROOTFS_DIR/etc/grub.d/09_shadhin-bangla-os"
run_as_root chmod 0755 "$ROOTFS_DIR/etc/grub.d/09_shadhin-bangla-os"

run_as_root ln -sfn ../usr/lib/os-release "$ROOTFS_DIR/etc/os-release"
run_as_root chroot "$ROOTFS_DIR" /usr/sbin/update-grub

run_as_root chroot "$ROOTFS_DIR" /usr/bin/dpkg-query \
  -W '-f=${Package}\t${Version}\n' > "$BUILD_DIR/rootfs-packages.txt"
sha256sum "$BUILD_DIR/rootfs-packages.txt" > "$BUILD_DIR/rootfs-packages.sha256"
touch "$BUILD_DIR/.branding-phase5-ready"

cat > "$BUILD_DIR/branding-build-report.txt" <<EOF
Project: $DISTRO_NAME
Phase: 5 - browser and branding
Browser: Firefox ESR
Wallpaper: /usr/share/backgrounds/shadhin-bangla-os.svg
Logo: /usr/share/icons/hicolor/scalable/apps/shadhin-bangla-os.svg
Target identity: $DISTRO_PRETTY
EOF

unmount_rootfs
trap - EXIT
log "Phase 5 Firefox ESR and branding applied to $ROOTFS_DIR"
