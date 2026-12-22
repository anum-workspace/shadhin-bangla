# Release Process

1. Complete all build phases and run `make verify`.
2. Run `make test` and review `build/test-report.txt` and per-test logs.
3. Confirm BIOS and UEFI boot in QEMU and physical hardware.
4. Perform an installation test to a disposable disk; QEMU boot smoke tests
   alone do not verify a complete installation.
5. Run `make release` to create `output/RELEASE-MANIFEST.txt`; review its
   source revision and worktree state.
6. Commit the reviewed source changes and create the documented version tag.
7. Publish the ISO, checksums, release manifest, test report, and upstream component license
   notices.

`make release` requires every test group to pass and verifies the ISO and report
checksums. It creates a candidate manifest only; it does not commit, tag, upload,
or publish anything.

Example tagging after reviewing and committing:

```bash
git tag -a "v$(cat VERSION)" -m "Shadhin Bangla OS $(cat VERSION)"
git push origin "v$(cat VERSION)"
```

No ISO or checksum should be published until it was actually built and tested.
