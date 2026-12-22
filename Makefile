SHELL := /bin/bash
.PHONY: help deps download configure rootfs desktop installer iso test verify clean build

help:
	@printf '%s\n' \
	  'Shadhin Bangla OS build targets:' \
	  '  make deps        Install Debian build dependencies' \
	  '  make download    Refresh APT metadata and download release metadata' \
	  '  make configure   Validate configuration and package lists' \
	  '  make rootfs      Phase 2 target (not yet implemented)' \
	  '  make desktop     Phase 5 target (not yet implemented)' \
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
	@printf '%s\n' 'Phase 2 not implemented. Run make configure to validate Phase 1.' >&2
	@exit 2

desktop:
	@printf '%s\n' 'Phase 5 not implemented. Run make configure to validate Phase 1.' >&2
	@exit 2

installer:
	@printf '%s\n' 'Phase 6 not implemented. Run make configure to validate Phase 1.' >&2
	@exit 2

iso:
	@printf '%s\n' 'Phase 7 not implemented. Run make configure to validate Phase 1.' >&2
	@exit 2

test:
	./tests/build/test-phase1.sh
	./scripts/verify.sh

verify:
	./scripts/verify.sh

clean:
	./scripts/clean.sh

build:
	./scripts/build.sh
