SHELL := /bin/bash
.PHONY: help deps download configure rootfs system desktop branding installer iso run test verify checksums release usb-list usb-dry-run usb-write clean build

help:
	@printf '%s\n' \
	  'Shadhin Bangla OS build targets:' \
	  '  make deps        Install Debian build dependencies' \
	  '  make download    Refresh APT metadata and download release metadata' \
	  '  make configure   Validate configuration and package lists' \
	  '  make rootfs      Build the Debian 12 minimal root filesystem' \
	  '  make system      Apply base system, networking, and boot configuration' \
	  '  make desktop     Install and configure XFCE4 desktop' \
	  '  make branding    Install Firefox ESR and Shadhin branding' \
	  '  make installer   Build Debian Installer customization payload' \
	  '  make iso         Assemble the BIOS/UEFI install ISO' \
	  '  make run         Boot the ISO interactively in QEMU' \
	  '                   Set BOOT_MODE=uefi for UEFI boot' \
	  '  make test        Run available validation tests' \
	  '  make verify      Run static Phase 1 verification' \
	  '  make checksums   Regenerate ISO checksum manifests' \
	  '  make release     Prepare a verified release candidate' \
	  '  make usb-list    List candidate USB devices (read-only)' \
	  '  make usb-dry-run DEVICE=/dev/sdX  Validate a USB target without writing' \
	  '  make usb-write DEVICE=/dev/sdX    Write ISO after explicit confirmation' \
	  '  make clean       Remove generated build and output files' \
	  '  make build       Run the complete build orchestration'

deps:
	./scripts/install-deps.sh

download:
	./scripts/download.sh

configure:
	./scripts/configure.sh

rootfs:
	./scripts/run-in-podman.sh ./scripts/build-rootfs.sh

system:
	./scripts/run-in-podman.sh ./scripts/configure-system.sh

desktop:
	./scripts/run-in-podman.sh ./scripts/build-desktop.sh

branding:
	./scripts/run-in-podman.sh ./scripts/build-branding.sh

installer:
	./scripts/run-in-podman.sh ./scripts/build-installer.sh

iso:
	./scripts/run-in-podman.sh ./scripts/build-iso.sh

BOOT_MODE ?= bios
MEMORY ?= 2048
run:
	./scripts/run-iso.sh "$(BOOT_MODE)" "$(MEMORY)"

test:
	./scripts/run-tests.sh

verify:
	./scripts/verify.sh

checksums:
	./scripts/generate-checksums.sh

release: checksums
	./scripts/prepare-release.sh
	./scripts/generate-checksums.sh

usb-list:
	./scripts/write-usb.sh --list

usb-dry-run:
	@test -n "$(DEVICE)" || { echo 'Set DEVICE=/dev/<whole-disk>' >&2; exit 2; }
	./scripts/write-usb.sh --dry-run "$(DEVICE)"

usb-write:
	@test -n "$(DEVICE)" || { echo 'Set DEVICE=/dev/<whole-disk>' >&2; exit 2; }
	./scripts/write-usb.sh --write "$(DEVICE)"

clean:
	./scripts/clean.sh

build:
	./scripts/run-in-podman.sh ./scripts/build.sh
