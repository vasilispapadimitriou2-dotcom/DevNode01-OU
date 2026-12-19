#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd -- "${SCRIPT_DIR}/.." && pwd)"
IMAGE_PATH="${1:-${PROJECT_DIR}/dist/devnode01-usb-x86_64-0.1.0-alpha.5.img}"
DIST_DIR="${PROJECT_DIR}/dist"

require_command() {
  command -v "$1" >/dev/null 2>&1 || {
    echo "Required command not found: $1" >&2
    exit 1
  }
}
for tool in qemu-system-x86_64 timeout parted mdir mcopy grep mktemp; do
  require_command "${tool}"
done
test -s "${IMAGE_PATH}" || {
  echo "USB image not found: ${IMAGE_PATH}" >&2
  exit 1
}
mkdir -p "${DIST_DIR}"

echo "[USB smoke test] Checking MBR partition table"
PARTITION_REPORT="${DIST_DIR}/usb-image-partitions.txt"
parted --script "${IMAGE_PATH}" print > "${PARTITION_REPORT}"
grep -qi "msdos" "${PARTITION_REPORT}"
grep -qi "fat32" "${PARTITION_REPORT}"
grep -qi "esp" "${PARTITION_REPORT}"

# The data partition begins at 1 MiB (2048 * 512-byte sectors).
# mdir accepts directories, not individual files; use mcopy to verify exact
# bootloader and media-marker files can be read back from the FAT32 image.
MTOOLS_IMAGE="${IMAGE_PATH}@@1048576"
CHECK_DIR="$(mktemp -d)"
trap 'rm -rf "${CHECK_DIR}"' EXIT
mdir -i "${MTOOLS_IMAGE}" ::/boot/ > "${CHECK_DIR}/boot.list"
mdir -i "${MTOOLS_IMAGE}" ::/EFI/BOOT/ > "${CHECK_DIR}/efi.list"
grep -qi "vmlinuz" "${CHECK_DIR}/boot.list"
grep -qi "initramfs.cpio.gz" "${CHECK_DIR}/boot.list"
grep -qi "rootfs.squashfs" "${CHECK_DIR}/boot.list"
grep -qi "BOOTX64.EFI" "${CHECK_DIR}/efi.list"
mcopy -i "${MTOOLS_IMAGE}" ::/EFI/BOOT/BOOTX64.EFI "${CHECK_DIR}/BOOTX64.EFI"
mcopy -i "${MTOOLS_IMAGE}" ::/.devnode01-live "${CHECK_DIR}/.devnode01-live"
test -s "${CHECK_DIR}/BOOTX64.EFI"
test -f "${CHECK_DIR}/.devnode01-live"
echo "USB image preflight: PASS (MBR + FAT32 ESP + BIOS/UEFI GRUB files + DevNode01 marker)"

run_usb_boot_test() {
  local mode="$1"
  shift
  local log_path="${DIST_DIR}/qemu-usb-${mode}-smoke-test.log"
  local status=0

  echo "Starting QEMU USB ${mode^^} boot test..."
  set +e
  timeout 240s qemu-system-x86_64 \
    -machine q35,accel=tcg \
    -m 5120 \
    -device qemu-xhci,id=xhci \
    -drive if=none,id=usbdisk,format=raw,file="${IMAGE_PATH}" \
    -device usb-storage,drive=usbdisk,bus=xhci.0,bootindex=1 \
    -boot order=c \
    -display none \
    -serial stdio \
    -monitor none \
    -no-reboot \
    "$@" > "${log_path}" 2>&1
  status=$?
  set -e

  if grep -q "DEVNODE01_BOOT_OK" "${log_path}" && \
     grep -q "DEVNODE01_DEVICE_NODES_OK" "${log_path}" && \
     grep -q "ATHENA_LLAMA_MODEL_OK" "${log_path}" && \
     grep -q "ATHENA_LLAMA_SERVER_OK" "${log_path}" && \
     grep -q "DEVNODE01_DESKTOP_SERVER_OK" "${log_path}" && \
     grep -q "DEVNODE01_XORG_OK" "${log_path}" && \
     grep -q "DEVNODE01_BROWSER_FOUND" "${log_path}" && \
     grep -q "DEVNODE01_BROWSER_STARTING" "${log_path}"; then
    echo "QEMU USB ${mode^^} boot test: PASS (Live root, Athena model, desktop gateway, Xorg and browser markers found; qemu exit ${status})"
    return 0
  fi

  echo "QEMU USB ${mode^^} boot test: FAIL (qemu exit: ${status})" >&2
  cat "${log_path}" >&2
  return 1
}

BIOS_STATUS=0
run_usb_boot_test bios || BIOS_STATUS=$?

OVMF_CODE=""
OVMF_VARS_TEMPLATE=""
for candidate_dir in /usr/share/OVMF /usr/share/ovmf; do
  if [[ -f "${candidate_dir}/OVMF_CODE_4M.fd" && -f "${candidate_dir}/OVMF_VARS_4M.fd" ]]; then
    OVMF_CODE="${candidate_dir}/OVMF_CODE_4M.fd"
    OVMF_VARS_TEMPLATE="${candidate_dir}/OVMF_VARS_4M.fd"
    break
  elif [[ -f "${candidate_dir}/OVMF_CODE.fd" && -f "${candidate_dir}/OVMF_VARS.fd" ]]; then
    OVMF_CODE="${candidate_dir}/OVMF_CODE.fd"
    OVMF_VARS_TEMPLATE="${candidate_dir}/OVMF_VARS.fd"
    break
  fi
done
if [[ -z "${OVMF_CODE}" ]]; then
  echo "OVMF firmware pair not found. Install the ovmf package." >&2
  exit 1
fi

UEFI_VARS="${DIST_DIR}/OVMF_USB_VARS.test.fd"
cp "${OVMF_VARS_TEMPLATE}" "${UEFI_VARS}"
UEFI_STATUS=0
run_usb_boot_test uefi \
  -drive "if=pflash,format=raw,unit=0,readonly=on,file=${OVMF_CODE}" \
  -drive "if=pflash,format=raw,unit=1,file=${UEFI_VARS}" || UEFI_STATUS=$?
rm -f "${UEFI_VARS}"

if [[ "${BIOS_STATUS}" -ne 0 || "${UEFI_STATUS}" -ne 0 ]]; then
  echo "QEMU USB image validation failed (BIOS=${BIOS_STATUS}, UEFI=${UEFI_STATUS})." >&2
  exit 1
fi
echo "All QEMU USB image firmware boot tests passed."
