# Build Guide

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

## Clean

```bash
make clean
```

This removes generated files while preserving source and `.gitkeep` files.
