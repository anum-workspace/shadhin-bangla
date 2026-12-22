#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/common.sh"

load_config

iso="$OUTPUT_DIR/$ISO_NAME"

if [[ ! -f "$iso" || ! -f "$BUILD_DIR/.iso-phase7-ready" ]]; then
  log "SKIP: ISO validation - Phase 7 has not been assembled."
  log "Run 'make iso' to create $iso."
  exit 0
fi

fail=0
check() {
  local description="$1"
  shift
  if "$@"; then
    printf 'PASS: %s\n' "$description"
  else
    printf 'FAIL: %s\n' "$description" >&2
    fail=1
  fi
}

check "ISO exists" test -s "$iso"
check "ISO has ISO9660 signature" xorriso -indev "$iso" -pvd_info >/dev/null 2>&1
check "ISO checksum manifest exists" test -f "$OUTPUT_DIR/$ISO_NAME.sha256"
check "ISO SHA512 manifest exists" test -f "$OUTPUT_DIR/$ISO_NAME.sha512"
check "ISO build report exists" test -f "$OUTPUT_DIR/$ISO_NAME.build-report.txt"
check "ISO checksum verifies" bash -c 'cd "$1" && sha256sum --check "$2" >/dev/null' _ "$OUTPUT_DIR" "$ISO_NAME.sha256"
check "ISO SHA512 checksum verifies" bash -c 'cd "$1" && sha512sum --check "$2" >/dev/null' _ "$OUTPUT_DIR" "$ISO_NAME.sha512"
check "ISO tree contains Debian installer kernel" test -f "$BUILD_DIR/iso/tree/install.amd/vmlinuz"
check "ISO tree contains Debian installer initrd" test -f "$BUILD_DIR/iso/tree/install.amd/initrd.gz"
check "ISO tree contains preseed" test -f "$BUILD_DIR/iso/tree/preseed.cfg"
check "ISO tree contains EFI boot image" test -f "$BUILD_DIR/iso/tree/boot/grub/efi.img"
check "ISO tree contains isolinux boot file" test -f "$BUILD_DIR/iso/tree/isolinux/isolinux.bin"

if command -v qemu-system-x86_64 >/dev/null 2>&1; then
  log "Running an available 20-second QEMU boot smoke test..."
  if timeout 20s qemu-system-x86_64 \
    -machine accel=kvm:tcg \
    -m 1024 \
    -no-reboot \
    -nographic \
    -cdrom "$iso" \
    -boot d >"/tmp/shadhin-bangla-qemu-boot.log" 2>&1; then
    printf 'PASS: QEMU ISO boot command exited successfully\n'
  else
    status=$?
    if [[ $status -eq 124 ]]; then
      if grep -Eqi 'Debian|Shadhin|GRUB|ISOLINUX' "/tmp/shadhin-bangla-qemu-boot.log"; then
        printf 'PASS: QEMU reached installer boot output\n'
      else
        printf 'FAIL: QEMU did not show installer boot output\n' >&2
        fail=1
      fi
    else
      printf 'FAIL: QEMU ISO boot command failed\n' >&2
      fail=1
    fi
  fi
else
  log "SKIP: QEMU boot smoke test - qemu-system-x86_64 is unavailable."
fi

((fail == 0)) || die "One or more ISO tests failed."
log "All available ISO tests passed."
