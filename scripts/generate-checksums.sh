#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/common.sh"

load_config

iso="$OUTPUT_DIR/$ISO_NAME"
[[ -s "$iso" ]] || die "ISO not found or empty: $iso"
require_command sha256sum
require_command sha512sum

(
  cd "$OUTPUT_DIR"
  sha256_tmp="$(mktemp ".${ISO_NAME}.sha256.XXXXXX")"
  sha512_tmp="$(mktemp ".${ISO_NAME}.sha512.XXXXXX")"
  release_tmp="$(mktemp '.SHA256SUMS.XXXXXX')"
  trap 'rm -f -- "$sha256_tmp" "$sha512_tmp" "$release_tmp"' EXIT

  sha256sum "$ISO_NAME" > "$sha256_tmp"
  sha512sum "$ISO_NAME" > "$sha512_tmp"
  {
    sha256sum "$ISO_NAME"
    if [[ -s "$ISO_NAME.build-report.txt" ]]; then
      sha256sum "$ISO_NAME.build-report.txt"
    fi
    if [[ -s RELEASE-MANIFEST.txt ]]; then
      sha256sum RELEASE-MANIFEST.txt
    fi
  } > "$release_tmp"

  mv -f -- "$sha256_tmp" "$ISO_NAME.sha256"
  mv -f -- "$sha512_tmp" "$ISO_NAME.sha512"
  mv -f -- "$release_tmp" SHA256SUMS
)

(
  cd "$OUTPUT_DIR"
  sha256sum --check "$ISO_NAME.sha256"
  sha512sum --check "$ISO_NAME.sha512"
  sha256sum --check SHA256SUMS
)
if [[ -s "$BUILD_DIR/rootfs-packages.txt" ]]; then
  (
    cd "$BUILD_DIR"
    sha256sum --check rootfs-packages.sha256
  )
fi
log "SHA-256 and SHA-512 manifests regenerated and verified."
