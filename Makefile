SHELL := /bin/bash
.PHONY: help deps download configure rootfs system desktop branding installer iso test verify clean build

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
	  '  make installer   Phase 6 target (not yet implemented)' \
	  '  make iso         Phase 7 target (not yet implemented)' \
	  '  make test        Run available validation tests' \
	  '  make verify      Run static Phase 1 verification' \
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
	@printf '%s\n' 'Phase 6 not implemented. Run make configure to validate Phase 1.' >&2
	@exit 2

iso:
	@printf '%s\n' 'Phase 7 not implemented. Run make configure to validate Phase 1.' >&2
	@exit 2

test:
	./tests/build/test-phase1.sh
	./scripts/test-rootfs.sh
	./scripts/test-system.sh
	./scripts/test-desktop.sh
	./scripts/test-branding.sh

verify:
	./scripts/verify.sh

clean:
	./scripts/clean.sh

build:
	./scripts/run-in-podman.sh ./scripts/build.sh
