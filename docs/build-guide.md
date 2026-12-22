# Build Guide

## Podman build runtime

The build host may be Ubuntu or Debian. Real rootfs, system, desktop, and
branding phases run automatically in the Debian 12 Podman image:

```bash
podman --version
make rootfs
make system
make desktop
make branding
make build
```

The container is privileged and mounts this repository at `/workspace`. It
installs the build tools inside the container and leaves generated files in
the repository's `build/` and `output/` directories.

## Supported build host

Use amd64 Debian 12 Bookworm. Building on another distribution or architecture
is rejected by host validation.

## Install dependencies

```bash
make deps
```

The dependency installer uses `apt-get` and requests privilege through `sudo`
when necessary.

## Configure

```bash
make configure
```

This validates configuration files and package lists and generates
`build/shadhin-build.conf`.

## Download metadata

```bash
make download
```

This refreshes APT metadata and saves official Debian Bookworm release metadata
under `build/cache/repository/`.

## Test and verify

```bash
make test
make verify
```

## Phase 1 build preparation

```bash
./scripts/build.sh
# or
make build
```

The command validates host, dependencies, disk space, configuration, package
metadata, and generated build settings. It does not claim to produce an ISO
before the later build phases are implemented.

## Build the Phase 2 root filesystem

```bash
make rootfs
```

This must run on amd64 Debian 12 Bookworm with root or sudo access. The script:

- creates `build/rootfs/` through debootstrap
- configures official Debian Bookworm and security repositories
- mounts `proc`, `sys`, and `dev` inside the root filesystem
- installs the configured base, networking, and edge package lists
- optionally installs firmware from `packages/firmware.txt`
- writes `build/rootfs-packages.txt`
- writes `build/rootfs-packages.sha256`
- writes `build/rootfs-build-report.txt`

Run `make test` for static Phase 1 checks and root filesystem validation. If
`build/rootfs/.shadhin-rootfs-ready` does not exist, the rootfs test reports a
clear skip rather than claiming the build succeeded.

## Clean

```bash
make clean
```

This removes generated files while preserving source and `.gitkeep` files.

## Apply and test Phase 3 system configuration

After `make rootfs` has completed on a Debian 12 build host:

```bash
make system
make test
```

`make system` is rerunnable and applies the settings in `config/system.conf`
and `system/`. It configures NetworkManager as the default network service,
enables systemd-sysv, generates locales, sets `Asia/Dhaka` as the default
timezone, prepares GRUB defaults, creates the USB udev rule, and regenerates
the initramfs.

## Apply and test Phase 4 XFCE desktop

After the root filesystem and Phase 3 system configuration exist:

```bash
make desktop
make test
```

This installs the package list in `packages/desktop.txt` and copies native XFCE
XFconf XML, LightDM settings, `/etc/skel` desktop shortcuts, and the desktop
settings helper into the root filesystem.

## Apply and test Phase 5 browser and branding

After the XFCE desktop build:

```bash
make branding
make test
```

`make branding` installs `packages/browser.txt`, adds the SVG wallpaper and
logo under `/usr/share`, sets target OS identity files, adds Firefox ESR
desktop integration and privacy policies, and runs `update-grub`.

## Apply and test Phase 6 Debian Installer customization

```bash
make installer
make test
```

The installer payload is written to `build/installer/`. It contains the
canonical preseed, manual partition recipe, GRUB boot definitions, optional
installer configuration, and simple-cdd profile. The default preseed does not
choose or erase a disk.

## Apply and test Phase 7 ISO assembly

```bash
make iso
make test
```

`make iso` downloads a pinned Debian 12.11.0 amd64 netinst image, verifies its
SHA-256 checksum, extracts it, injects `installer/preseed/preseed.cfg`, rebuilds
the ISO for BIOS and UEFI, and writes artifacts to `output/`.

## Phase 8 verification and release checksums

```bash
make verify
make test
make checksums
```

`make test` saves individual logs under `build/test-results/` and an overall
report at `build/test-report.txt`. Tests identify runtime stages that have not
been built as skipped rather than treating those skips as successful checks.
`make checksums` regenerates and verifies ISO SHA-256/SHA-512 manifests and the
release `output/SHA256SUMS` manifest.

## Run the installer ISO

```bash
make run
make run BOOT_MODE=uefi
make run BOOT_MODE=bios MEMORY=4096
```

The QEMU run target verifies the ISO checksum and starts the installer
interactively with a persistent qcow2 virtual target disk attached as virtio
storage. The default disk capacity is 32 GB and is controlled by
`QEMU_DISK_SIZE_GB` in `config/build.conf`; increasing the value grows an
existing image but never shrinks it. The disk file lives under `build/qemu/`.
No physical host drive is exposed to QEMU. The host needs `qemu-system-x86`
and `qemu-utils`; UEFI mode also needs OVMF firmware (`ovmf` on Debian/Ubuntu).
To reset the virtual installer disk, remove the generated qcow2 file after
closing QEMU.
