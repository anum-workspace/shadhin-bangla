#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/common.sh"

require_phase1_dependencies
load_config

mkdir -p "$CACHE_DIR/repository"

log "Refreshing APT package metadata for Debian $DEBIAN_RELEASE..."
run_as_root apt-get update

release_url="${DEBIAN_REPOSITORY}/dists/${DEBIAN_RELEASE}"
for file in InRelease Release Release.gpg; do
  log "Downloading $file..."
  curl --fail --location --retry 3 --output "$CACHE_DIR/repository/$file" "$release_url/$file"
done

keyring="/usr/share/keyrings/debian-archive-keyring.gpg"
if [[ -r "$keyring" ]] && command -v gpgv >/dev/null 2>&1; then
  gpgv --keyring "$keyring" \
    "$CACHE_DIR/repository/Release.gpg" \
    "$CACHE_DIR/repository/Release"
  log "Debian Release file signature verified."
else
  log "WARNING: Debian archive keyring is unavailable; Release signature was not verified."
fi

sha256sum "$CACHE_DIR/repository/InRelease" \
  "$CACHE_DIR/repository/Release" \
  "$CACHE_DIR/repository/Release.gpg" > "$CACHE_DIR/repository/SHA256SUMS"

log "APT metadata refresh and release metadata download completed."
