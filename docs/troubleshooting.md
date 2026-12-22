# Troubleshooting

## Unsupported host

Run the build on amd64 Debian 12 Bookworm. Debian 12 is identified from
`/etc/os-release`.

## Missing dependencies

Run `make deps`, then rerun `make verify`.

## Insufficient disk

The default requirement is 25 GB, configurable with `MIN_FREE_DISK_GB` in
`config/build.conf`.

## Package metadata signature warning

Install `debian-keyring` and verify network access to `deb.debian.org`.
