#!/usr/bin/env bash
set -Eeuo pipefail

if [[ $# -ne 2 ]]; then
  printf 'Usage: %s USERNAME "Full Name"\n' "$0" >&2
  exit 2
fi

username="$1"
fullname="$2"

if [[ ! "$username" =~ ^[a-z_][a-z0-9_-]*[$]?$ ]]; then
  printf 'ERROR: invalid Linux username: %s\n' "$username" >&2
  exit 2
fi

command -v adduser >/dev/null 2>&1 ||
  { printf 'ERROR: adduser is unavailable in the target system.\n' >&2; exit 1; }

if id "$username" >/dev/null 2>&1; then
  usermod -aG sudo "$username"
else
  adduser --disabled-password --gecos "$fullname" "$username"
  usermod -aG sudo "$username"
fi

printf 'Created or updated administrator account: %s\n' "$username"
