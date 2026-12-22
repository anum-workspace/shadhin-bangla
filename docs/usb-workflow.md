# USB and Portable Repository Workflow

Copy the repository to an external filesystem using a normal file copy or Git
clone. Generated `build/` and `output/` directories are Git-ignored.

```bash
git clone <repository-url>
cd shadhin-bangla-os
make deps
make build
```

Do not store a large ISO or package cache in Git.

## Write the finished ISO to USB

The USB writer uses the verified ISO and its adjacent SHA-256 file. First list
devices, then perform a non-writing validation:

```bash
make usb-list
make usb-dry-run DEVICE=/dev/sdX
```

Only after verifying the listed model, size, transport, and device path:

```bash
make usb-write DEVICE=/dev/sdX
```

The writer requires a whole disk identified by Linux as USB/removable, rejects
mounted devices and the running system disk, checks capacity and ISO checksum,
and prompts for the exact `ERASE /dev/...` confirmation. Writing is destructive.
Do not use a partition path such as `/dev/sdX1`. Close applications using the
device before writing.
