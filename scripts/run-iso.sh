#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/common.sh"
load_config

mode="${1:-bios}"
memory="${2:-2048}"
iso="$OUTPUT_DIR/$ISO_NAME"

if [[ $# -gt 2 || ( "$mode" != "bios" && "$mode" != "uefi" ) ]]; then
  printf 'Usage: %s [bios|uefi] [MEMORY-MB]\n' "$0" >&2
  exit 2
fi

[[ "$memory" =~ ^[0-9]+$ ]] && ((memory >= 512)) ||
  die "Memory must be a whole number of megabytes, at least 512."
[[ "$QEMU_DISK_SIZE_GB" =~ ^[0-9]+$ ]] &&
  ((QEMU_DISK_SIZE_GB >= 8 && QEMU_DISK_SIZE_GB <= 2048)) ||
  die "QEMU_DISK_SIZE_GB must be between 8 and 2048."
[[ -s "$iso" ]] || die "ISO not found: $iso. Build it first with 'make iso'."
[[ -f "$iso.sha256" ]] || die "Missing checksum: $iso.sha256. Run 'make checksums'."

require_command qemu-system-x86_64
require_command qemu-img
require_command sha256sum
(
  cd "$OUTPUT_DIR"
  sha256sum --check "$ISO_NAME.sha256"
)

mkdir -p "$(dirname "$QEMU_DISK_PATH")"
if [[ -e "$QEMU_DISK_PATH" ]]; then
  [[ -f "$QEMU_DISK_PATH" ]] ||
    die "QEMU disk path exists but is not a regular file: $QEMU_DISK_PATH"
  current_disk_bytes="$(qemu-img info --output=json "$QEMU_DISK_PATH" |
    sed -n 's/.*"virtual-size":[[:space:]]*\([0-9][0-9]*\).*/\1/p')"
  [[ "$current_disk_bytes" =~ ^[0-9]+$ ]] ||
    die "Could not read the virtual size of $QEMU_DISK_PATH."
  desired_disk_bytes=$((QEMU_DISK_SIZE_GB * 1024 * 1024 * 1024))
  if ((current_disk_bytes < desired_disk_bytes)); then
    log "Growing QEMU virtual disk to ${QEMU_DISK_SIZE_GB} GB..."
    qemu-img resize "$QEMU_DISK_PATH" "${QEMU_DISK_SIZE_GB}G"
  else
    log "Keeping existing QEMU virtual disk size ($((current_disk_bytes / 1024 / 1024 / 1024)) GB)."
  fi
else
  log "Creating sparse ${QEMU_DISK_SIZE_GB} GB QEMU virtual disk..."
  qemu-img create -f qcow2 "$QEMU_DISK_PATH" "${QEMU_DISK_SIZE_GB}G"
fi

qemu_args=(
  -machine accel=kvm:tcg
  -m "$memory"
  -no-reboot
  -cdrom "$iso"
  -boot d
  -nic user,model=virtio-net-pci
  -drive "file=$QEMU_DISK_PATH,if=virtio,format=qcow2"
)

temporary_vars=""
if [[ "$mode" == "uefi" ]]; then
  require_command mktemp
  firmware_code=""
  firmware_vars=""
  for firmware_root in /usr/share/OVMF /usr/share/edk2/ovmf; do
    if [[ -r "$firmware_root/OVMF_CODE_4M.fd" && -r "$firmware_root/OVMF_VARS_4M.fd" ]]; then
      firmware_code="$firmware_root/OVMF_CODE_4M.fd"
      firmware_vars="$firmware_root/OVMF_VARS_4M.fd"
      break
    fi
    if [[ -r "$firmware_root/OVMF_CODE.fd" && -r "$firmware_root/OVMF_VARS.fd" ]]; then
      firmware_code="$firmware_root/OVMF_CODE.fd"
      firmware_vars="$firmware_root/OVMF_VARS.fd"
      break
    fi
  done
  [[ -n "$firmware_code" ]] ||
    die "OVMF firmware not found. Install the 'ovmf' package for UEFI mode."

  temporary_vars="$(mktemp)"
  cp "$firmware_vars" "$temporary_vars"
  qemu_args+=(
    -drive "if=pflash,format=raw,unit=0,readonly=on,file=$firmware_code"
    -drive "if=pflash,format=raw,unit=1,file=$temporary_vars"
  )
fi

cleanup() {
  if [[ -n "$temporary_vars" ]]; then
    rm -f -- "$temporary_vars"
  fi
}
trap cleanup EXIT

log "Starting the Shadhin Bangla OS installer ISO in QEMU ($mode, ${memory} MB RAM)."
log "Installer target disk: $QEMU_DISK_PATH (${QEMU_DISK_SIZE_GB} GB virtual capacity)."
log "Only this qcow2 file is attached; no physical disk is exposed to QEMU."
qemu-system-x86_64 "${qemu_args[@]}"
