# Partitioning policy

Supported installer policy:

- Manual partitioning remains available.
- ext4 is the target root filesystem.
- EFI systems use a FAT32 EFI System Partition.
- BIOS systems use an MBR or GPT disk and install GRUB.
- No disk is selected automatically by the default preseed.
- Automated profiles require explicit reviewer approval and disposable testing.
