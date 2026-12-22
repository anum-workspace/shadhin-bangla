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
    config/system.conf \
    config/build.conf
  do
    [[ -r "$REPO_ROOT/$file" ]] || die "Missing configuration: $file"
    # shellcheck disable=SC1090
    source "$REPO_ROOT/$file"
  done

  export REPO_ROOT DISTRO_NAME DISTRO_ID DISTRO_CODENAME DISTRO_PRETTY DISTRO_VERSION
  export ARCH DEB_ARCH DEBIAN_RELEASE DEBIAN_REPOSITORY DEBIAN_SECURITY_REPOSITORY APT_COMPONENTS
  export BUILD_DIR OUTPUT_DIR CACHE_DIR ROOTFS_DIR ISO_NAME MIN_FREE_DISK_GB
  export SYSTEM_HOSTNAME SYSTEM_LOCALE SYSTEM_ADDITIONAL_LOCALES
  export SYSTEM_DEFAULT_LOCALE SYSTEM_TIMEZONE SYSTEM_KEYMAP NETWORK_MANAGER
  export DISPLAY_SERVER DESKTOP_ENVIRONMENT DISPLAY_MANAGER PANEL_LAYOUT THEME
  export WINDOW_MANAGER_THEME ICON_THEME PANEL_HEIGHT
  export DEBIAN_NETINST_URL DEBIAN_NETINST_SHA256
  export QEMU_DISK_PATH QEMU_DISK_SIZE_GB
}

validate_host() {
  [[ "$(uname -m)" == "x86_64" || "$(uname -m)" == "amd64" ]] ||
    die "Unsupported host architecture: $(uname -m). Shadhin Bangla OS currently requires amd64."

  if [[ "${SHADHIN_IN_PODMAN:-0}" == "1" ]]; then
    [[ -r /etc/os-release ]] || die "Cannot read /etc/os-release in the build container."
    # shellcheck disable=SC1091
    source /etc/os-release
    [[ "${ID:-}" == "debian" && "${VERSION_ID:-}" == "12" ]] ||
      die "Build container is not Debian 12 Bookworm."
    return
  fi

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

mount_rootfs() {
  mkdir -p "$ROOTFS_DIR"/{proc,sys,dev,dev/pts}
  run_as_root mountpoint -q "$ROOTFS_DIR/proc" ||
    run_as_root mount -t proc proc "$ROOTFS_DIR/proc"
  run_as_root mountpoint -q "$ROOTFS_DIR/sys" ||
    run_as_root mount -t sysfs sysfs "$ROOTFS_DIR/sys"
  if ! run_as_root mountpoint -q "$ROOTFS_DIR/dev"; then
    run_as_root mount --rbind /dev "$ROOTFS_DIR/dev"
    run_as_root mount --make-rslave "$ROOTFS_DIR/dev"
  fi
  run_as_root mountpoint -q "$ROOTFS_DIR/dev/pts" ||
    run_as_root mount -t devpts devpts "$ROOTFS_DIR/dev/pts"
}

unmount_rootfs() {
  run_as_root umount -l "$ROOTFS_DIR/dev/pts" 2>/dev/null || true
  run_as_root umount -l "$ROOTFS_DIR/dev" 2>/dev/null || true
  run_as_root umount -l "$ROOTFS_DIR/proc" 2>/dev/null || true
  run_as_root umount -l "$ROOTFS_DIR/sys" 2>/dev/null || true
}

ROOTFS_RESOLV_BACKUP=""
prepare_rootfs_resolver() {
  local resolver="$ROOTFS_DIR/etc/resolv.conf"
  [[ -e "$resolver" || -L "$resolver" ]] ||
    die "Root filesystem resolver is missing: $resolver"
  ROOTFS_RESOLV_BACKUP="$(mktemp "$BUILD_DIR/.resolv.conf.XXXXXX")"
  run_as_root cp -a "$resolver" "$ROOTFS_RESOLV_BACKUP"

  local host_resolver="/etc/resolv.conf"
  if [[ -s /run/systemd/resolve/resolv.conf ]]; then
    host_resolver="/run/systemd/resolve/resolv.conf"
  fi
  run_as_root rm -f -- "$resolver"
  run_as_root cp "$host_resolver" "$resolver"
}

restore_rootfs_resolver() {
  [[ -n "$ROOTFS_RESOLV_BACKUP" ]] || return 0
  local resolver="$ROOTFS_DIR/etc/resolv.conf"
  run_as_root rm -f -- "$resolver"
  run_as_root cp -a "$ROOTFS_RESOLV_BACKUP" "$resolver"
  run_as_root rm -f -- "$ROOTFS_RESOLV_BACKUP"
  ROOTFS_RESOLV_BACKUP=""
}

