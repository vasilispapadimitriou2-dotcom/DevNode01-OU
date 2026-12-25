#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "$BASH_SOURCE")" && pwd)"
PINEPHONE_DIR="$(cd -- "$SCRIPT_DIR/.." && pwd)"
CONFIG_DIR="$HOME/.config/devnode01-pinephone"
WORK_DIR="$HOME/.cache/devnode01-pinephone/pmbootstrap"
CONFIG="$CONFIG_DIR/pmbootstrap_v3.cfg"
TIMESTAMP="$(date -u +%Y%m%d-%H%M%S)"
RESULT_DIR="$PINEPHONE_DIR/test-results/$TIMESTAMP"
LOG="$RESULT_DIR/qemu.log"

fail() {
  echo "ERROR: $*" >&2
  exit 1
}

[[ "$(uname -m)" == "x86_64" ]] || fail "Run this test on the x86_64 Arch Linux PC."
[[ "$(id -u)" -ne 0 ]] || fail "Do not run pmbootstrap as root."
command -v pmbootstrap >/dev/null 2>&1 || fail "pmbootstrap is missing."
command -v qemu-system-aarch64 >/dev/null 2>&1 || fail "Install qemu-system-aarch64 first."
[[ -s "$CONFIG" ]] || fail "pmbootstrap config not found. Run build-pinephone.sh first."
[[ -s "$PINEPHONE_DIR/dist/LATEST" ]] || fail "No build output found. Run build-pinephone.sh first."

pmb() {
  pmbootstrap -c "$CONFIG" -w "$WORK_DIR" "$@"
}

mkdir -p "$RESULT_DIR"
echo "Starting ARM64 QEMU test."
echo "CPU: Cortex-A53 | RAM: 2048 MiB | Accelerator: TCG (no KVM)"
echo "This is a generic ARM virtual machine test, not PinePhone motherboard emulation."
echo "Close the QEMU window to finish."

if pmb qemu --image-size=4G --memory=2048 --no-kvm --cpu=cortex-a53 --tablet --display=gtk --host-qemu > "$LOG" 2>&1; then
  cat "$LOG"
  {
    echo "Result: QEMU process exited successfully"
    echo "Target: AArch64 generic QEMU virtual machine"
    echo "PinePhone hardware emulation: not provided"
    echo "Manual guest boot/login/session checks: operator must record separately"
    echo "Log: qemu.log"
  } > "$RESULT_DIR/RESULT.txt"
  echo "QEMU process completed. Review the guest session and record the manual checklist in the PinePhone README."
else
  status=$?
  cat "$LOG"
  {
    echo "Result: QEMU process failed"
    echo "Exit status: $status"
    echo "Target: AArch64 generic QEMU virtual machine"
    echo "PinePhone hardware emulation: not provided"
    echo "Log: qemu.log"
  } > "$RESULT_DIR/RESULT.txt"
  echo "QEMU test failed; log saved to $LOG" >&2
  exit "$status"
fi
