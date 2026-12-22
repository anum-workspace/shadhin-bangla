# Release Process

1. Complete all build phases and verification.
2. Test BIOS and UEFI boot in QEMU and physical hardware.
3. Test installation to a disposable disk.
4. Generate SHA-256 and SHA-512 checksums.
5. Commit source changes and tag the release.
6. Publish checksums and upstream component license notices.

No ISO or checksum should be published until it was actually built and tested.
