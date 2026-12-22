#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/common.sh"

load_config

version="$(tr -d '[:space:]' < "$REPO_ROOT/VERSION")"
[[ "$version" =~ ^[0-9]+(\.[0-9]+){1,2}$ ]] ||
  die "VERSION must be a numeric dotted release such as 1.0 or 1.0.0."

iso="$OUTPUT_DIR/$ISO_NAME"
test_report="$BUILD_DIR/test-report.txt"
test_results="$BUILD_DIR/test-results/results.tsv"

[[ -s "$iso" ]] || die "Release ISO is missing: $iso"
[[ -s "$test_report" ]] || die "Test report is missing. Run 'make test' first."
[[ -s "$test_results" ]] || die "Test result table is missing. Run 'make test' first."
grep -qx 'Overall: PASSED' "$test_report" ||
  die "Latest test report is not fully passing."
if awk -F '\t' '$2 != "PASSED" { failed = 1 } END { exit failed }' "$test_results"; then
  :
else
  die "Release requires every test group to pass; skipped or failed tests remain."
fi

(
  cd "$OUTPUT_DIR"
  sha256sum --check "$ISO_NAME.sha256"
  sha512sum --check "$ISO_NAME.sha512"
  sha256sum --check SHA256SUMS
)
(
  cd "$BUILD_DIR"
  sha256sum --check test-report.txt.sha256
)

if source_revision="$(git -C "$REPO_ROOT" rev-parse --verify HEAD 2>/dev/null)"; then
  :
else
  source_revision="uncommitted"
fi

dirty_count="$(git -C "$REPO_ROOT" status --porcelain | wc -l | tr -d '[:space:]')"
manifest="$OUTPUT_DIR/RELEASE-MANIFEST.txt"
temporary_manifest="$(mktemp "$OUTPUT_DIR/.release-manifest.XXXXXX")"
trap 'rm -f -- "$temporary_manifest"' EXIT

cat > "$temporary_manifest" <<EOF
Project: $DISTRO_NAME
Release version: $version
Suggested Git tag: v$version
Candidate status: NOT PUBLISHED
Generated UTC: $(date -u +'%Y-%m-%dT%H:%M:%SZ')
Source revision: $source_revision
Uncommitted path count: $dirty_count
ISO: $ISO_NAME
ISO size bytes: $(stat -c '%s' "$iso")
ISO SHA256: $(awk '{print $1}' "$OUTPUT_DIR/$ISO_NAME.sha256")
ISO SHA512: $(awk '{print $1}' "$OUTPUT_DIR/$ISO_NAME.sha512")
Test report: build/test-report.txt
Test report SHA256: $(awk '{print $1}' "$BUILD_DIR/test-report.txt.sha256")
Tests: all required groups passed; see build/test-results/
Installation: QEMU boot smoke tests only; full install and physical hardware testing remain release-owner gates
EOF

mv -f -- "$temporary_manifest" "$manifest"
trap - EXIT
log "Verified release candidate manifest written to $manifest"
log "No Git tag, commit, upload, or publication was performed."
