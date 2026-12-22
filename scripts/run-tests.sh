#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/common.sh"

load_config
mkdir -p "$BUILD_DIR/test-results"

results_file="$BUILD_DIR/test-results/results.tsv"
report_file="$BUILD_DIR/test-report.txt"
: > "$results_file"

failed=0
test_scripts=(
  "$REPO_ROOT/tests/build/test-phase1.sh"
  "$SCRIPT_DIR/test-rootfs.sh"
  "$SCRIPT_DIR/test-system.sh"
  "$SCRIPT_DIR/test-desktop.sh"
  "$SCRIPT_DIR/test-branding.sh"
  "$SCRIPT_DIR/test-installer.sh"
  "$SCRIPT_DIR/test-iso.sh"
  "$REPO_ROOT/tests/build/test-usb.sh"
)

for test_script in "${test_scripts[@]}"; do
  name="$(basename "$test_script" .sh)"
  log_file="$BUILD_DIR/test-results/$name.log"
  log "Running $name..."

  if "$test_script" >"$log_file" 2>&1; then
    if grep -q 'SKIP:' "$log_file"; then
      status="SKIPPED"
    else
      status="PASSED"
    fi
  else
    status="FAILED"
    failed=1
  fi

  printf '%s\t%s\t%s\n' "$name" "$status" "test-results/$name.log" >> "$results_file"
  cat "$log_file"
done

{
  printf 'Project: %s\n' "$DISTRO_NAME"
  printf 'Phase: 8 - validation and test report\n'
  printf 'Generated: %s UTC\n' "$(date -u +'%Y-%m-%dT%H:%M:%SZ')"
  printf 'Debian base: %s\n' "$DEBIAN_RELEASE"
  printf 'Architecture: %s\n' "$DEB_ARCH"
  printf 'Host: %s\n' "$(uname -srm)"
  printf '\nTest results:\n'
  printf '%-24s %-10s %s\n' 'TEST' 'STATUS' 'LOG'
  while IFS=$'\t' read -r name status logfile; do
    printf '%-24s %-10s %s\n' "$name" "$status" "$logfile"
  done < "$results_file"
  printf '\nArtifacts:\n'
  if [[ -s "$OUTPUT_DIR/$ISO_NAME" ]]; then
    printf 'ISO: output/%s (%s bytes)\n' "$ISO_NAME" "$(stat -c '%s' "$OUTPUT_DIR/$ISO_NAME")"
    printf 'SHA256: %s\n' "$(awk '{print $1}' "$OUTPUT_DIR/$ISO_NAME.sha256")"
    printf 'SHA512: %s\n' "$(awk '{print $1}' "$OUTPUT_DIR/$ISO_NAME.sha512")"
  else
    printf 'ISO: not available\n'
  fi
  printf '\nOverall: %s\n' "$([[ $failed -eq 0 ]] && printf PASSED || printf FAILED)"
} > "$report_file"

(
  cd "$BUILD_DIR"
  sha256sum test-report.txt > test-report.txt.sha256
)

log "Test report written to $report_file"
((failed == 0)) || die "One or more test scripts failed. See $report_file."
