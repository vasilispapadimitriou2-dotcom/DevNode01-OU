#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "$BASH_SOURCE")" && pwd)"
PINEPHONE_DIR="$(cd -- "$SCRIPT_DIR/.." && pwd)"
CONFIG_DIR="$HOME/.config/devnode01-pinephone"
WORK_DIR="$HOME/.cache/devnode01-pinephone/pmbootstrap"
CONFIG="$CONFIG_DIR/pmbootstrap_v3.cfg"
JOBS="$(printenv PMB_JOBS 2>/dev/null || true)"
if [[ -z "$JOBS" ]]; then JOBS=2; fi
TIMESTAMP="$(date -u +%Y%m%d-%H%M%S)"
OUT_DIR="$PINEPHONE_DIR/dist/$TIMESTAMP"

fail() {
  echo "ERROR: $*" >&2
  exit 1
}

if [[ "$(uname -m)" != "x86_64" ]]; then
  fail "Build host must be x86_64. This script targets the original PinePhone ARM64."
fi
if [[ "$(id -u)" -eq 0 ]]; then
  fail "Do not run pmbootstrap as root. Run this script as your normal user."
fi
command -v pmbootstrap >/dev/null 2>&1 || fail "pmbootstrap is missing. Run setup-host-arch.sh first."
command -v sha256sum >/dev/null 2>&1 || fail "sha256sum is required."

mkdir -p "$CONFIG_DIR" "$WORK_DIR" "$OUT_DIR"

pmb() {
  pmbootstrap -c "$CONFIG" -w "$WORK_DIR" -j "$JOBS" "$@"
}

if [[ ! -s "$CONFIG" ]]; then
  echo "First-time pmbootstrap setup."
  echo "When prompted, choose the current stable Nura channel."
  echo "The target device and UI are set to pine64-pinephone and phosh after setup."
  pmb init
fi

echo "Selecting original PinePhone and Phosh..."
pmb config device pine64-pinephone
pmb config ui phosh

echo "Updating Nura device/package definitions..."
pmb pull

echo "Current pmbootstrap configuration:"
pmb status | tee "$OUT_DIR/pmbootstrap-status.txt"

echo "Building PinePhone installation (no SD/eMMC device will be written)..."
pmb install

echo "Exporting build artefacts..."
EXPORT_DIR="$OUT_DIR/export"
mkdir -p "$EXPORT_DIR"
pmb export "$EXPORT_DIR"

[[ -d "$EXPORT_DIR" ]] || fail "pmbootstrap export directory was not created."
if ! find "$EXPORT_DIR" -type f -print -quit | grep -q .; then
  fail "pmbootstrap export completed but produced no files."
fi

{
  echo "Product: DevNode01 Mobile - PinePhone engineering build"
  echo "Target: PINE64 PinePhone (pine64-pinephone)"
  echo "Architecture: aarch64"
  echo "UI: Phosh"
  echo "Upstream: Nura / pmbootstrap"
  echo "Build host: $(uname -srmo)"
  echo "pmbootstrap: $(pmbootstrap --version 2>&1 | head -n 1)"
  echo "Build time UTC: $(date -u +%Y-%m-%dT%H:%M:%SZ)"
  echo "QEMU validation: not run by this script"
  echo "Physical device validation: not run"
  echo "Internal storage writes: none"
} > "$OUT_DIR/BUILD-INFO.txt"

find "$EXPORT_DIR" -type f -print0 | sort -z | xargs -0 -r sha256sum > "$OUT_DIR/SHA256SUMS"
printf '%s\n' "$OUT_DIR" > "$PINEPHONE_DIR/dist/LATEST"

echo
echo "PinePhone build/export completed."
echo "Output: $OUT_DIR"
echo "Checksums: $OUT_DIR/SHA256SUMS"
echo "Next: bash mobile/pinephone/build/test-pinephone-qemu.sh"
echo "No SD card or internal storage was written."
