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
check "ISO has El Torito BIOS and UEFI boot entries" bash -c '
  report="$(xorriso -indev "$1" -report_el_torito as_mkisofs 2>&1)"
  grep -q "^-b " <<<"$report" && grep -q "^-e " <<<"$report"
' _ "$iso"
check "ISO checksum manifest exists" test -f "$OUTPUT_DIR/$ISO_NAME.sha256"
check "ISO SHA512 manifest exists" test -f "$OUTPUT_DIR/$ISO_NAME.sha512"
check "ISO build report exists" test -f "$OUTPUT_DIR/$ISO_NAME.build-report.txt"
check "ISO checksum verifies" bash -c 'cd "$1" && sha256sum --check "$2" >/dev/null' _ "$OUTPUT_DIR" "$ISO_NAME.sha256"
check "ISO SHA512 checksum verifies" bash -c 'cd "$1" && sha512sum --check "$2" >/dev/null' _ "$OUTPUT_DIR" "$ISO_NAME.sha512"
check "ISO tree contains Debian installer kernel" test -f "$BUILD_DIR/iso/tree/install.amd/vmlinuz"
check "ISO tree contains Debian installer initrd" test -f "$BUILD_DIR/iso/tree/install.amd/initrd.gz"
check "ISO tree contains preseed" test -f "$BUILD_DIR/iso/tree/preseed.cfg"
check "ISO preseed applies target setup" grep -q 'configure-target.sh' "$BUILD_DIR/iso/tree/preseed.cfg"
check "ISO tree contains Shadhin target setup" test -x "$BUILD_DIR/iso/tree/shadhin/installer/scripts/configure-target.sh"
check "ISO tree contains project wallpaper" test -f "$BUILD_DIR/iso/tree/shadhin/branding/wallpaper/shadhin-bangla-os.svg"
check "ISO tree contains EFI boot image" test -f "$BUILD_DIR/iso/tree/boot/grub/efi.img"
check "ISO tree contains isolinux boot file" test -f "$BUILD_DIR/iso/tree/isolinux/isolinux.bin"

if command -v qemu-system-x86_64 >/dev/null 2>&1 &&
  command -v qemu-img >/dev/null 2>&1; then
  mkdir -p "$BUILD_DIR/test-results"
  bios_log="$BUILD_DIR/test-results/qemu-bios.log"
  smoke_disk="$BUILD_DIR/test-results/qemu-smoke-disk.qcow2"
  qemu-img create -f qcow2 "$smoke_disk" 8G >/dev/null
  trap 'rm -f -- "$smoke_disk"' EXIT
  check "QEMU test target disk created" test -s "$smoke_disk"
  check "QEMU test target disk uses qcow2" bash -c 'qemu-img info "$1" | grep -q "file format: qcow2"' _ "$smoke_disk"
  log "Running an available 20-second QEMU BIOS boot smoke test..."
  if timeout 20s qemu-system-x86_64 \
    -machine accel=kvm:tcg \
    -m 1024 \
    -no-reboot \
    -nographic \
    -cdrom "$iso" \
    -drive "file=$smoke_disk,if=virtio,format=qcow2" \
    -boot d >"$bios_log" 2>&1; then
    printf 'PASS: QEMU ISO boot command exited successfully\n'
  else
    status=$?
    if [[ $status -eq 124 ]]; then
      if grep -Eqi 'ISOLINUX|GRUB|Debian GNU/Linux installer' "$bios_log"; then
        printf 'PASS: QEMU BIOS reached installer boot output\n'
      else
        printf 'FAIL: QEMU BIOS did not show installer boot output\n' >&2
        fail=1
      fi
    else
      printf 'FAIL: QEMU ISO boot command failed\n' >&2
      fail=1
    fi
  fi

  ovmf_code=""
  ovmf_vars=""
  for firmware_root in /usr/share/OVMF /usr/share/edk2/ovmf; do
    if [[ -r "$firmware_root/OVMF_CODE_4M.fd" && -r "$firmware_root/OVMF_VARS_4M.fd" ]]; then
      ovmf_code="$firmware_root/OVMF_CODE_4M.fd"
      ovmf_vars="$firmware_root/OVMF_VARS_4M.fd"
      break
    fi
    if [[ -r "$firmware_root/OVMF_CODE.fd" && -r "$firmware_root/OVMF_VARS.fd" ]]; then
      ovmf_code="$firmware_root/OVMF_CODE.fd"
      ovmf_vars="$firmware_root/OVMF_VARS.fd"
      break
    fi
  done

  if [[ -n "$ovmf_code" ]]; then
    uefi_vars_copy="$BUILD_DIR/test-results/OVMF_VARS.fd"
    uefi_log="$BUILD_DIR/test-results/qemu-uefi.log"
    cp "$ovmf_vars" "$uefi_vars_copy"
    log "Running an available 20-second QEMU UEFI boot smoke test..."
    if timeout 20s qemu-system-x86_64 \
      -machine q35,accel=tcg \
      -m 1024 \
      -no-reboot \
      -nographic \
      -monitor none \
      -drive if=pflash,format=raw,unit=0,readonly=on,file="$ovmf_code" \
      -drive if=pflash,format=raw,unit=1,file="$uefi_vars_copy" \
      -cdrom "$iso" \
      -drive "file=$smoke_disk,if=virtio,format=qcow2" \
      -boot d >"$uefi_log" 2>&1; then
      printf 'PASS: QEMU UEFI ISO boot command exited successfully\n'
    else
      status=$?
      if [[ $status -eq 124 ]] && grep -Eqi 'GRUB|Debian GNU/Linux installer|Welcome' "$uefi_log"; then
        printf 'PASS: QEMU UEFI reached bootloader or installer output\n'
      else
        printf 'FAIL: QEMU UEFI boot did not reach expected boot output (exit $status)\n' >&2
        fail=1
      fi
    fi
    rm -f -- "$uefi_vars_copy"
  else
    log "SKIP: QEMU UEFI boot test - OVMF firmware is unavailable."
  fi
  rm -f -- "$smoke_disk"
  trap - EXIT
else
  log "SKIP: QEMU boot smoke test - qemu-system-x86_64 or qemu-img is unavailable."
fi

((fail == 0)) || die "One or more ISO tests failed."
log "All available ISO tests passed."
