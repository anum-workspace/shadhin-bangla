#!/usr/bin/env bash
set -Eeuo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
readonly REPO_ROOT

log() {
  printf '[Shadhin Bangla OS] %s\n' "$*" >&2
}

die() {
  printf '[Shadhin Bangla OS] ERROR: %s\n' "$*" >&2
  exit 1
}

require_command() {
  command -v "$1" >/dev/null 2>&1 || die "Required command '$1' is missing. Run 'make deps' on a Debian 12 build host."
}

load_config() {
  local file
  for file in \
    config/distro.conf \
    config/architecture.conf \
    config/release.conf \
    config/kernel.conf \
    config/desktop.conf \
    config/installer.conf \
    config/branding.conf \
    config/build.conf
  do
    [[ -r "$REPO_ROOT/$file" ]] || die "Missing configuration: $file"
    # shellcheck disable=SC1090
    source "$REPO_ROOT/$file"
  done

  export REPO_ROOT DISTRO_NAME DISTRO_ID DISTRO_CODENAME DISTRO_PRETTY DISTRO_VERSION
  export ARCH DEB_ARCH DEBIAN_RELEASE DEBIAN_REPOSITORY DEBIAN_SECURITY_REPOSITORY APT_COMPONENTS
  export BUILD_DIR OUTPUT_DIR CACHE_DIR ROOTFS_DIR ISO_NAME MIN_FREE_DISK_GB
}

validate_host() {
  [[ "$(uname -m)" == "x86_64" || "$(uname -m)" == "amd64" ]] ||
    die "Unsupported host architecture: $(uname -m). Shadhin Bangla OS currently requires amd64."

  [[ -r /etc/os-release ]] || die "Cannot read /etc/os-release."
  # shellcheck disable=SC1091
  source /etc/os-release
  [[ "${ID:-}" == "debian" ]] || die "Build host is not Debian. Debian 12 Bookworm is required."

  if [[ "${VERSION_ID:-}" != "12" ]]; then
    die "Unsupported Debian host version '${VERSION_ID:-unknown}'. Debian 12 Bookworm is required."
  fi
}

check_disk_space() {
  require_command df
  local available_kb
  available_kb="$(df -Pk "$REPO_ROOT" | awk 'NR==2 {print $4}')"
  local required_kb=$((MIN_FREE_DISK_GB * 1024 * 1024))
  ((available_kb >= required_kb)) ||
    die "Insufficient disk space: at least ${MIN_FREE_DISK_GB} GB is required in $REPO_ROOT."
  log "Available disk space: $((available_kb / 1024 / 1024)) GB"
}

require_phase1_dependencies() {
  local missing=0
  local command
  for command in bash curl gpg gpgv apt-get dpkg awk sha256sum df tar; do
    if ! command -v "$command" >/dev/null 2>&1; then
      log "Missing dependency: $command"
      missing=1
    fi
  done
  ((missing == 0)) || die "Missing Phase 1 dependencies. Run 'make deps' or install them manually."
}

run_as_root() {
  if [[ "$(id -u)" -eq 0 ]]; then
    "$@"
  elif command -v sudo >/dev/null 2>&1; then
    sudo "$@"
  else
    die "This operation requires root privileges, but sudo is unavailable."
  fi
}

