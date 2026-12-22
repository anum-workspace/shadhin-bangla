#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/common.sh"

load_config

require_command podman

if [[ $# -eq 0 ]]; then
  die "Usage: scripts/run-in-podman.sh COMMAND [ARGUMENT...]"
fi

[[ "$(uname -m)" == "x86_64" || "$(uname -m)" == "amd64" ]] ||
  die "Podman build host must be amd64/x86_64."

mkdir -p "$BUILD_DIR" "$OUTPUT_DIR"
if [[ "$(id -u)" -eq 0 ]]; then
  podman_cmd=(podman)
else
  require_command sudo
  podman_cmd=(sudo -A podman)
fi

"${podman_cmd[@]}" volume create shadhin-bangla-rootfs >/dev/null 2>&1 || true

podman_args=(
  run --rm
  --privileged
  --network host
  --workdir /workspace
  --env SHADHIN_IN_PODMAN=1
  --env DEBIAN_FRONTEND=noninteractive
  --volume "$REPO_ROOT:/workspace"
)

case " $* " in
  *" build-rootfs.sh "*|*" build.sh "*|*" configure-system.sh "*|*" build-desktop.sh "*|*" build-branding.sh "*|*" build-installer.sh "*)
    podman_args+=(--volume shadhin-bangla-rootfs:/workspace/build/rootfs)
    ;;
esac

log "Running build command in the Debian 12 Podman container..."
"${podman_cmd[@]}" "${podman_args[@]}" \
  "$PODMAN_IMAGE" \
  bash -lc '
    apt-get update
    apt-get install -y \
      bash ca-certificates curl gnupg debian-keyring gpgv apt dpkg \
      debootstrap mount util-linux procps parted dosfstools \
      grub-pc-bin grub-efi-amd64-bin xorriso isolinux syslinux-utils \
      squashfs-tools qemu-system-x86 git make sudo
    exec "$@"
  ' bash "$@"
