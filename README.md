# Shadhin Bangla OS

Shadhin Bangla OS is a planned minimal Linux distribution based on Debian 12
Bookworm and XFCE4. Its initial target is amd64 desktop, low-resource, and edge
hardware. BIOS and UEFI installation, Debian Installer, GRUB, ext4, X11, and
systemd are project targets.

## Current status

Phase 1 is implemented: repository structure, build configuration, package
lists, a Bash build library, dependency installation, release metadata
download, configuration validation, Make targets, static verification, and
Phase 1 tests.

Phase 2 is implemented: a rerunnable debootstrap/chroot pipeline builds the
minimal Bookworm root filesystem, mounts system pseudo-filesystems for package
installation, writes a package manifest, and validates rootfs essentials.

Phase 3 is implemented: the root filesystem pipeline applies hostname, locale,
timezone, NetworkManager, sudo, USB udev, systemd, GRUB defaults, and initramfs
configuration. Live hardware and ISO testing remain outside the source-only
environment.

Phase 4 is implemented: the root filesystem receives XFCE4, Xorg, LightDM, the
Thunar/Terminal defaults, bottom taskbar XML, system tray, clock, Whisker
menu, and per-user `/etc/skel` desktop configuration.

Phase 5 is implemented: Firefox ESR is installed through the browser package
list, target `/etc/os-release` and login banners are branded, XFCE receives a
project wallpaper, the logo is installed, Firefox enterprise policies are
applied, and GRUB branding fragments are generated.

Phase 6 is implemented: Debian Installer customization includes a manual-only
default preseed, ext4 partition guidance, EFI and BIOS GRUB boot definitions,
a normal-user policy, and a simple-cdd profile. It does not perform or claim
any destructive disk operation.

Phase 7 assembles a pinned Debian 12.11.0 amd64 netinst ISO, adds the Shadhin
preseed and boot entries, and writes hybrid BIOS/UEFI output plus SHA-256,
SHA-512, and build-report files.

Phase 8 provides host-independent static verification, package and ISO
validation, BIOS/UEFI QEMU smoke tests when available, checksum regeneration,
per-test logs, and a consolidated report at `build/test-report.txt`.
The ISO preseed invokes an installer target-configuration script so the
installed target receives the project OS identity, XFCE defaults, wallpaper,
network settings, and GRUB configuration.

Phase 9 provides a verified release-candidate manifest and guarded USB writing
tools. Release preparation does not tag or publish. USB writing requires an
explicit whole-device path and confirmation.

## Requirements

- Debian 12 Bookworm on an amd64 build host
- Internet access to official Debian repositories
- sudo or direct root access for package installation and build stages
- At least 25 GB free disk space
- 8 GB RAM or more recommended

You may run Ubuntu or another amd64 Linux host: root filesystem, system,
desktop, and branding commands are executed in a privileged Debian 12 Podman
container configured in `config/build.conf`. Install Podman on the host first.

## Quick start

```bash
make help
make deps
make configure
make download
make test
make build
```

Prepare a release candidate after the build and tests pass:

```bash
make release
```

List USB devices and write an image only after confirming the exact target:

```bash
make usb-list
make usb-dry-run DEVICE=/dev/sdX
make usb-write DEVICE=/dev/sdX
```

Replace `/dev/sdX` with the verified removable whole-disk device. Writing
erases its existing contents.

Boot the installer ISO interactively in QEMU without writing to a disk:

```bash
make run
make run BOOT_MODE=uefi
make run BOOT_MODE=bios MEMORY=4096
```

The run target verifies the ISO checksum first. Install `qemu-system-x86` on
the host, and install `ovmf` as well for UEFI mode.
It creates and attaches a persistent sparse qcow2 installer disk, configured
by `QEMU_DISK_SIZE_GB` in `config/build.conf` (32 GB by default). This is a
virtual disk file under `build/qemu/`, not a physical host drive.

`make build` performs the complete Phase 1 build preparation. Later phases will
continue the orchestration through root filesystem, desktop, installer, and ISO
assembly.

## Repository layout

- `config/`: distribution, architecture, release, desktop, installer, and build
  settings
- `packages/`: minimal package and exclusion lists
- `scripts/`: build and validation automation
- `desktop/`, `branding/`, `system/`, `installer/`: target customization inputs
- `docs/`: architecture and operating documentation
- `build/`: generated, Git-ignored build state
- `output/`: generated release artifacts

No full root filesystem, package cache, or ISO is stored in this repository.

## Source ownership

Project scripts and configuration are owned by the Shadhin Bangla OS
contributors. Debian packages, the Linux kernel, XFCE, Firefox ESR, Debian
Installer, and other third-party components remain the property of their
respective upstream projects and are distributed under their own licenses.

## Documentation

- [Architecture](docs/architecture.md)
- [Build guide](docs/build-guide.md)
- [Contributing](CONTRIBUTING.md)

