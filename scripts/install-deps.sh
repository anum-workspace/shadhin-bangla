#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/common.sh"

load_config

if command -v podman >/dev/null 2>&1; then
  log "Preparing the Debian 12 Podman build runtime..."
  if [[ "$(id -u)" -eq 0 ]]; then
    podman pull "$PODMAN_IMAGE"
  else
    require_command sudo
    sudo -A podman pull "$PODMAN_IMAGE"
  fi
  log "Podman runtime is ready. Build tools are installed inside the container."
  exit 0
fi

if [[ -r /etc/os-release ]]; then
  # shellcheck disable=SC1091
  source /etc/os-release
  [[ "${ID:-}" == "debian" && "${VERSION_ID:-}" == "12" ]] ||
    die "Podman is required because this host is not Debian 12."
else
  die "Podman is unavailable and /etc/os-release cannot be read."
fi

require_command apt-get
require_command dpkg

log "Installing the Debian build tools..."

run_as_root apt-get update
run_as_root env DEBIAN_FRONTEND=noninteractive apt-get install -y \
  bash curl ca-certificates gnupg debian-keyring \
  debootstrap apt dpkg dpkg-dev devscripts build-essential \
  dosfstools parted grub-pc-bin grub-efi-amd64-bin \
  xorriso isolinux syslinux-utils squashfs-tools \
  qemu-system-x86 shellcheck git make

log "Dependencies installed. Review the package set with 'dpkg-query -W'."
