#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd -- "${SCRIPT_DIR}/.." && pwd)"
IMAGE_PATH="${1:-${PROJECT_DIR}/dist/devnode01-usb-x86_64-0.1.0-alpha.5.img}"
DIST_DIR="${PROJECT_DIR}/dist"
PREFLIGHT_DIR="$(mktemp -d)"
LOOP_DEVICE=""

cleanup() {
  set +e
  if [[ -n "${LOOP_DEVICE}" ]]; then sudo losetup -d "${LOOP_DEVICE}"; fi
  rm -rf "${PREFLIGHT_DIR}"
}
trap cleanup EXIT

for tool in qemu-system-x86_64 timeout python3 losetup partprobe udevadm fsck.vfat mdir mcopy grub-file sudo sleep; do
  command -v "${tool}" >/dev/null 2>&1 || { echo "Missing required command: ${tool}" >&2; exit 1; }
done
test -s "${IMAGE_PATH}" || { echo "Raw USB image not found: ${IMAGE_PATH}" >&2; exit 1; }
mkdir -p "${DIST_DIR}"

python3 "${PROJECT_DIR}/scripts/validate-raw-gpt.py" "${IMAGE_PATH}"

LOOP_DEVICE="$(sudo losetup --find --show --partscan "${IMAGE_PATH}")"
sudo partprobe "${LOOP_DEVICE}" || true
sudo udevadm settle || true
PARTITION="${LOOP_DEVICE}p1"
for attempt in $(seq 1 40); do
  [[ -b "${PARTITION}" ]] && break
  sleep 0.25
done
if [[ ! -b "${PARTITION}" ]]; then
  echo "EFI partition device did not appear for ${LOOP_DEVICE}." >&2
  exit 1
fi

sudo fsck.vfat -n "${PARTITION}"
# loop partition nodes are root-owned on GitHub Actions runners.
# Read the mounted image's FAT32 contents with the same privileges used for fsck.
sudo mdir -i "${PARTITION}" ::/.devnode01-live
sudo mdir -i "${PARTITION}" ::/EFI/BOOT/BOOTX64.EFI
sudo mdir -i "${PARTITION}" ::/boot/vmlinuz
sudo mdir -i "${PARTITION}" ::/boot/initramfs.cpio.gz
sudo mdir -i "${PARTITION}" ::/boot/rootfs.squashfs
sudo mcopy -i "${PARTITION}" ::/EFI/BOOT/BOOTX64.EFI "${PREFLIGHT_DIR}/BOOTX64.EFI"
grub-file --is-x86_64-efi "${PREFLIGHT_DIR}/BOOTX64.EFI"
echo "FAT32/UEFI preflight: PASS (marker, EFI loader, kernel, initramfs and SquashFS present)"
sudo losetup -d "${LOOP_DEVICE}"
LOOP_DEVICE=""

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
  echo "OVMF firmware pair not found." >&2
  exit 1
fi

UEFI_VARS="${PREFLIGHT_DIR}/OVMF_VARS.test.fd"
cp "${OVMF_VARS_TEMPLATE}" "${UEFI_VARS}"
LOG_PATH="${DIST_DIR}/qemu-uefi-usb-smoke-test.log"
STATUS=0
set +e
timeout 180s qemu-system-x86_64 \
  -machine q35,accel=tcg \
  -m 5120 \
  -drive "if=none,id=usbboot,format=raw,readonly=on,file=${IMAGE_PATH}" \
  -device qemu-xhci,id=usb-controller \
  -device usb-storage,drive=usbboot,bootindex=1 \
  -boot order=c \
  -display none \
  -serial stdio \
  -monitor none \
  -no-reboot \
  -drive "if=pflash,format=raw,unit=0,readonly=on,file=${OVMF_CODE}" \
  -drive "if=pflash,format=raw,unit=1,file=${UEFI_VARS}" \
  > "${LOG_PATH}" 2>&1
STATUS=$?
set -e

if grep -q "DEVNODE01_BOOT_OK" "${LOG_PATH}" && \
   grep -q "DEVNODE01_DEVICE_NODES_OK" "${LOG_PATH}" && \
   grep -q "ATHENA_LLAMA_MODEL_OK" "${LOG_PATH}" && \
   grep -q "ATHENA_LLAMA_SERVER_OK" "${LOG_PATH}" && \
   grep -q "DEVNODE01_DESKTOP_SERVER_OK" "${LOG_PATH}" && \
   grep -q "DEVNODE01_XORG_OK" "${LOG_PATH}" && \
   grep -q "DEVNODE01_BROWSER_FOUND" "${LOG_PATH}" && \
   grep -q "DEVNODE01_BROWSER_STARTING" "${LOG_PATH}"; then
  echo "QEMU UEFI USB boot smoke test: PASS (Live root, Athena, desktop gateway, Xorg and browser startup verified; qemu exit ${STATUS})"
else
  echo "QEMU UEFI USB boot smoke test: FAIL (qemu exit ${STATUS})" >&2
  cat "${LOG_PATH}" >&2
  exit 1
fi
