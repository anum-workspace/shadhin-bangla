#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/common.sh"

validate_host
require_command apt-get
require_command dpkg

log "Installing the Phase 1 Debian build tools..."

run_as_root apt-get update
run_as_root env DEBIAN_FRONTEND=noninteractive apt-get install -y \
  bash curl ca-certificates gnupg debian-keyring \
  debootstrap apt dpkg dpkg-dev devscripts build-essential \
  dosfstools parted grub-pc-bin grub-efi-amd64-bin \
  xorriso isolinux syslinux-utils squashfs-tools \
  qemu-system-x86 shellcheck git make

log "Dependencies installed. Review the package set with 'dpkg-query -W'."
