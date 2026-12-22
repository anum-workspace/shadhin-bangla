#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/common.sh"

load_config

for command in curl sha256sum xorriso grub-mkrescue; do
  require_command "$command"
done

mkdir -p "$CACHE_DIR/iso" "$BUILD_DIR/iso" "$OUTPUT_DIR"

source_iso="$CACHE_DIR/iso/debian-12.11.0-amd64-netinst.iso"
source_iso_sha="$CACHE_DIR/iso/debian-12.11.0-amd64-netinst.iso.sha256"
iso_tree="$BUILD_DIR/iso/tree"

if [[ ! -f "$source_iso" ]]; then
  log "Downloading pinned Debian 12.11.0 amd64 netinst ISO..."
  curl --fail --location --retry 3 --continue-at - \
    --output "$source_iso" "$DEBIAN_NETINST_URL"
fi

printf '%s  %s\n' "$DEBIAN_NETINST_SHA256" "$source_iso" > "$source_iso_sha"
sha256sum --check "$source_iso_sha"
log "Pinned Debian netinst ISO checksum verified."

if [[ -d "$iso_tree" ]]; then
  rm -rf -- "$iso_tree"
fi
mkdir -p "$iso_tree"

log "Extracting Debian netinst ISO..."
xorriso -osirrox on -indev "$source_iso" -extract / "$iso_tree"

if [[ -f "$REPO_ROOT/installer/preseed/preseed.cfg" ]]; then
  cp "$REPO_ROOT/installer/preseed/preseed.cfg" "$iso_tree/preseed.cfg"
fi

mkdir -p "$iso_tree/shadhin"
for asset_dir in branding desktop system; do
  cp -a "$REPO_ROOT/$asset_dir" "$iso_tree/shadhin/"
done
mkdir -p "$iso_tree/shadhin/installer/scripts" "$iso_tree/shadhin/scripts"
cp "$REPO_ROOT/installer/scripts/"*.sh "$iso_tree/shadhin/installer/scripts/"
cp "$REPO_ROOT/scripts/apply-desktop-settings.sh" "$iso_tree/shadhin/scripts/"
chmod 0755 "$iso_tree/shadhin/installer/scripts/"*.sh

if [[ -f "$iso_tree/isolinux/isolinux.cfg" ]]; then
  cat > "$iso_tree/isolinux/extra.cfg" <<'EOF'
label shadhin
  menu label ^Install Shadhin Bangla OS
  kernel /install.amd/vmlinuz
  append vga=788 initrd=/install.amd/initrd.gz priority=high locale=en_US.UTF-8 preseed/file=/cdrom/preseed.cfg --
EOF
fi

if [[ -f "$iso_tree/boot/grub/grub.cfg" ]]; then
  cat > "$iso_tree/boot/grub/10-shadhin.cfg" <<'EOF'
menuentry "Install Shadhin Bangla OS" {
    set gfxpayload=keep
    linux /install.amd/vmlinuz priority=high locale=en_US.UTF-8 preseed/file=/cdrom/preseed.cfg --
    initrd /install.amd/initrd.gz
}
EOF
  cat "$iso_tree/boot/grub/10-shadhin.cfg" >> "$iso_tree/boot/grub/grub.cfg"
fi

cp "$REPO_ROOT/branding/boot/issue" "$iso_tree/README.txt"

efi_img="$iso_tree/boot/grub/efi.img"
isolinux_bin="$iso_tree/isolinux/isolinux.bin"
mbr_bin="/usr/lib/ISOLINUX/isohdpfx.bin"
output_iso="$OUTPUT_DIR/$ISO_NAME"
rm -f -- "$output_iso"

log "Assembling BIOS/UEFI hybrid ISO..."
if [[ -f "$efi_img" && -f "$isolinux_bin" && -f "$mbr_bin" ]]; then
  xorriso -as mkisofs \
    -iso-level 3 \
    -full-iso9660-filenames \
    -r -J -joliet-long \
    -V "SHADHIN_1_AMD64" \
    -partition_offset 16 \
    -isohybrid-mbr "$mbr_bin" \
    -c isolinux/boot.cat \
    -b isolinux/isolinux.bin \
    -no-emul-boot -boot-load-size 4 -boot-info-table \
    -eltorito-alt-boot \
    -e boot/grub/efi.img \
    -no-emul-boot \
    -isohybrid-gpt-basdat \
    -o "$output_iso" \
    "$iso_tree"
else
  log "Using grub-mkrescue fallback for ISO assembly."
  grub-mkrescue -o "$output_iso" "$iso_tree"
fi

(
  cd "$OUTPUT_DIR"
  sha256sum "$ISO_NAME" > "$ISO_NAME.sha256"
  sha512sum "$ISO_NAME" > "$ISO_NAME.sha512"
)

cat > "$OUTPUT_DIR/$ISO_NAME.build-report.txt" <<EOF
Project: $DISTRO_NAME
Phase: 7 - ISO assembly
ISO: output/$ISO_NAME
Base installer: Debian 12.11.0 amd64 netinst
Source SHA256: $DEBIAN_NETINST_SHA256
Architecture: amd64
BIOS boot: isolinux
UEFI boot: EFI boot image
Preseed: included
Installed-system customization: Shadhin OS branding, XFCE defaults, network, locale, and GRUB
ISO SHA256: output/$ISO_NAME.sha256
ISO SHA512: output/$ISO_NAME.sha512
EOF

touch "$BUILD_DIR/.iso-phase7-ready"
log "Bootable ISO assembled at $output_iso"
