# Shadhin Bangla OS Architecture

## Base system

The target distribution is Debian 12 Bookworm for amd64. Package repositories
are official Debian repositories. The target init system is systemd and the
target bootloader is GRUB.

## Build model

The repository is the source of truth. Generated root filesystems, package
caches, installer trees, and ISO images remain under `build/` and `output/`
and must not be committed.

The build phases are:

1. Configuration and host validation
2. Minimal root filesystem construction
3. Base system configuration
4. XFCE desktop installation
5. Browser, terminal, file manager, and branding
6. Debian Installer customization
7. BIOS/UEFI ISO assembly
8. Testing and verification
9. Checksums and release automation

## Phase 1 implementation

Phase 1 provides:

- Repository-relative configuration in `config/`
- Package selection lists in `packages/`
- Shared Bash error handling and host checks
- Debian 12 dependency installation
- Official release metadata download
- Package-list and architecture validation
- Generated build configuration
- Make and direct-script entry points

Later phases require a privileged Debian 12 build host and are not represented
by placeholder ISO artifacts.

## Phase 2 and 3 implementation

Phase 2 creates a minimal root filesystem with debootstrap and package lists.
Phase 3 applies the base operating-system policy. Configuration is stored as
source files under `system/` and `config/system.conf`, while privileged rootfs
changes are performed by `scripts/configure-system.sh`.

## Phase 4 and 5 implementation

Phase 4 installs XFCE4, X11, LightDM, and native XFconf XML defaults.
Phase 5 installs Firefox ESR and applies project branding to OS identity,
login banners, wallpaper, icon assets, Firefox policy, and GRUB.
