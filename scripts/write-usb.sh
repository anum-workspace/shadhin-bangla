#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/common.sh"
load_config

list_devices() {
  require_command lsblk
  lsblk --paths --exclude 7,11 \
    --output PATH,SIZE,MODEL,TRAN,RM,TYPE,MOUNTPOINTS
}

if [[ "${1:-}" == "--list" && $# -eq 1 ]]; then
  list_devices
  exit 0
fi

if [[ $# -ne 2 || ( "$1" != "--dry-run" && "$1" != "--write" ) ]]; then
  printf 'Usage: %s --list | --dry-run DEVICE | --write DEVICE\n' "$0" >&2
  exit 2
fi

mode="$1"
iso="$OUTPUT_DIR/$ISO_NAME"
device="$(readlink -f -- "$2")"

[[ -s "$iso" ]] || die "ISO is missing or empty: $iso"
[[ -b "$device" ]] || die "Target must be an existing block device: $device"
[[ -f "$iso.sha256" ]] || die "Missing checksum file: $iso.sha256"

require_command sha256sum
require_command lsblk
require_command blockdev
require_command findmnt

(
  cd "$(dirname "$iso")"
  sha256sum --check "$(basename "$iso").sha256"
)

device_type="$(lsblk -dnro TYPE "$device")"
[[ "$device_type" == "disk" ]] ||
  die "Target must be a whole disk, not a partition: $device"

transport="$(lsblk -dnro TRAN "$device" | xargs)"
removable="$(lsblk -dnro RM "$device" | xargs)"
[[ "$transport" == "usb" || "$removable" == "1" ]] ||
  die "Target is not identified as USB/removable by the kernel: $device"

if lsblk -nrpo MOUNTPOINT "$device" | grep -q '[^[:space:]]'; then
  die "Target or one of its partitions is mounted. Unmount it before continuing."
fi

root_source="$(findmnt -nro SOURCE /)"
[[ -b "$root_source" ]] ||
  die "Cannot prove the target is separate from the running system root ($root_source); refusing."
if lsblk --inverse --paths --noheadings --output PATH "$root_source" |
  grep -Fxq "$device"; then
  die "Refusing to overwrite the device containing the running system root: $device"
fi

iso_size="$(stat -c '%s' "$iso")"
device_size="$(blockdev --getsize64 "$device")"
((device_size >= iso_size)) ||
  die "Target is too small: need $iso_size bytes, found $device_size bytes."

printf 'ISO:    %s (%s bytes)\n' "$iso" "$iso_size"
printf 'Target: %s (%s, %s, removable=%s)\n' \
  "$device" "$(lsblk -dnro MODEL "$device" | xargs)" "$transport" "$removable"

if [[ "$mode" == "--dry-run" ]]; then
  log "Dry run only. No disk writes were performed."
  log "To write, run: $0 --write '$device'"
  exit 0
fi

[[ -t 0 ]] || die "Interactive confirmation is required for USB writing."
printf 'This erases all data on %s. Type exactly: ERASE %s\n> ' "$device" "$device" >&2
read -r confirmation
[[ "$confirmation" == "ERASE $device" ]] ||
  die "Confirmation did not match; no data was written."

log "Writing ISO to $device..."
if [[ "$(id -u)" -eq 0 ]]; then
  dd if="$iso" of="$device" bs=4M status=progress conv=fsync
else
  command -v sudo >/dev/null 2>&1 ||
    die "Writing requires root privileges or sudo."
  sudo -A dd if="$iso" of="$device" bs=4M status=progress conv=fsync
fi

if [[ "$(id -u)" -eq 0 ]]; then
  blockdev --rereadpt "$device"
else
  sudo -A blockdev --rereadpt "$device"
fi
sync
log "USB media written and synchronized."
