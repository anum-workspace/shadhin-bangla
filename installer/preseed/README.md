# Debian Installer preseed

`preseed.cfg` configures locale, timezone, network, a normal user, and GRUB.
It deliberately does not select or erase a disk.

Manual partitioning remains the default. An optional `preseed/late_command`
must never be used for destructive operations unless it is reviewed and
explicitly enabled for a disposable test environment.
