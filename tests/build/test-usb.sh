#!/usr/bin/env bash
set -Eeuo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"

"$REPO_ROOT/scripts/write-usb.sh" --list >/dev/null

if "$REPO_ROOT/scripts/write-usb.sh" --write 2>/dev/null; then
  printf 'FAIL: USB writer accepted missing arguments\n' >&2
  exit 1
fi

printf 'PASS: USB writer lists devices and requires explicit arguments\n'
