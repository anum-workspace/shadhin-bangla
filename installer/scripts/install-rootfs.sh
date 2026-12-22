#!/usr/bin/env bash
set -Eeuo pipefail

# This helper is designed to run inside a Debian Installer target.
# It installs an already-built root filesystem and does not format disks.

if [[ $# -ne 2 ]]; then
  printf 'Usage: %s ROOTFS-MOUNTPOINT ROOTFS-ARCHIVE\n' "$0" >&2
  exit 2
fi

rootfs="$1"
archive="$2"

[[ -d "$rootfs" ]] || { printf 'ERROR: mountpoint does not exist: %s\n' "$rootfs" >&2; exit 1; }
[[ -f "$archive" ]] || { printf 'ERROR: root filesystem archive does not exist: %s\n' "$archive" >&2; exit 1; }

tar --extract --numeric-owner --xattrs --acls --file="$archive" --directory="$rootfs"
printf 'Root filesystem extracted to %s\n' "$rootfs"
