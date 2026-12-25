#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd -- "${SCRIPT_DIR}/.." && pwd)"
DIST_DIR="${PROJECT_DIR}/dist"
IMAGE_PATH="${1:-}"
if [[ -z "$IMAGE_PATH" ]]; then
  mapfile -t IMAGE_CANDIDATES < <(find "$DIST_DIR" -maxdepth 1 -type f -name "devnode01-usb-x86_64-*.img" -print | sort -V)
  [[ "${#IMAGE_CANDIDATES[@]}" -gt 0 ]] || { echo "No raw image found." >&2; exit 1; }
  IMAGE_PATH="${IMAGE_CANDIDATES[-1]}"
fi
PREFLIGHT_DIR="$(mktemp -d)"
LOOP_DEVICE=""
QEMU_PID=""

cleanup() {
  set +e
  if [[ -n "${QEMU_PID}" ]] && kill -0 "${QEMU_PID}" 2>/dev/null; then
    kill "${QEMU_PID}" 2>/dev/null || true
    wait "${QEMU_PID}" 2>/dev/null || true
  fi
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
SCREENSHOT_PATH="${DIST_DIR}/devnode01-alpha9-qemu-gui.png"
SCREENSHOT_PPM_PATH="${PREFLIGHT_DIR}/devnode01-alpha9-qemu-gui.ppm"
MONITOR_SOCKET="${PREFLIGHT_DIR}/qemu-monitor.sock"
rm -f "${LOG_PATH}" "${SCREENSHOT_PATH}" "${SCREENSHOT_PPM_PATH}"
: > "${LOG_PATH}"

# Keep the QEMU display backend private to the runner. The monitor screendump
# captures the desktop framebuffer after LXDE is ready; Firefox is intentionally manual.
qemu-system-x86_64 \
  -machine q35,accel=tcg \
  -m 5120 \
  -device virtio-vga \
  -drive "if=none,id=usbboot,format=raw,readonly=on,file=${IMAGE_PATH}" \
  -device qemu-xhci,id=usb-controller \
  -device usb-storage,drive=usbboot,bootindex=1 \
  -boot order=c \
  -display vnc=127.0.0.1:1 \
  -serial "file:${LOG_PATH}" \
  -monitor "unix:${MONITOR_SOCKET},server,nowait" \
  -no-reboot \
  -drive "if=pflash,format=raw,unit=0,readonly=on,file=${OVMF_CODE}" \
  -drive "if=pflash,format=raw,unit=1,file=${UEFI_VARS}" \
  > "${PREFLIGHT_DIR}/qemu-stderr.log" 2>&1 &
QEMU_PID=$!

READY=0
DEADLINE=$((SECONDS + 240))
while (( SECONDS < DEADLINE )); do
  if grep -q "DEVNODE01_DESKTOP_READY" "${LOG_PATH}"; then
    READY=1
    break
  fi
  if ! kill -0 "${QEMU_PID}" 2>/dev/null; then
    break
  fi
  sleep 2
done

if [[ "${READY}" -ne 1 ]]; then
  echo "QEMU UEFI USB GUI smoke test: FAIL (LXDE desktop-ready marker not observed within 240 seconds)." >&2
  cat "${LOG_PATH}" >&2
  cat "${PREFLIGHT_DIR}/qemu-stderr.log" >&2 || true
  exit 1
fi

# Allow the desktop panel and background to finish painting before taking the image.
sleep 5
if ! python3 - "\${MONITOR_SOCKET}" "\${SCREENSHOT_PPM_PATH}" <<'PYSCREEN'
import os
import socket
import sys
import time

monitor_path, ppm_path = sys.argv[1:3]
sock = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
sock.settimeout(1)
deadline = time.monotonic() + 15
while True:
    try:
        sock.connect(monitor_path)
        break
    except OSError:
        if time.monotonic() >= deadline:
            raise SystemExit("QEMU monitor socket did not become available.")
        time.sleep(0.2)

def read_hmp_prompt(label, timeout_seconds):
    response = bytearray()
    end = time.monotonic() + timeout_seconds
    while time.monotonic() < end:
        try:
            chunk = sock.recv(4096)
        except socket.timeout:
            continue
        if not chunk:
            raise SystemExit(
                "QEMU monitor closed while waiting for " + label + "; response: "
                + response.decode(errors="replace")
            )
        response.extend(chunk)
        if b"(qemu)" in response:
            return bytes(response)
    raise SystemExit(
        "Timed out waiting for QEMU monitor " + label + "; response: "
        + response.decode(errors="replace")
    )

try:
    # Wait for the complete initial HMP prompt before sending a command.
    # A single recv() can return only the greeting and leave the initial
    # prompt queued; treating that prompt as the command reply races screendump.
    greeting = read_hmp_prompt("initial prompt", 15)
    print("QEMU HMP ready:", greeting.decode(errors="replace").strip())
    sock.sendall(("screendump " + ppm_path + chr(10)).encode())
    response = read_hmp_prompt("screendump reply", 20)
    print("QEMU screendump reply:", response.decode(errors="replace").strip())
    if b"Error" in response or b"failed" in response.lower():
        raise SystemExit(response.decode(errors="replace"))
finally:
    sock.close()

deadline = time.monotonic() + 10
while not os.path.isfile(ppm_path) or os.path.getsize(ppm_path) <= 1024:
    if time.monotonic() >= deadline:
        raise SystemExit("QEMU monitor acknowledged screendump but did not create the PPM desktop screenshot.")
    time.sleep(0.2)
PYSCREENPYSCREEN
then
  echo "QEMU screenshot capture failed; serial and emulator diagnostics follow:" >&2
  cat "${LOG_PATH}" >&2 || true
  cat "${PREFLIGHT_DIR}/qemu-stderr.log" >&2 || true
  exit 1
fi

test -s "${SCREENSHOT_PPM_PATH}"
python3 - "${SCREENSHOT_PPM_PATH}" "${SCREENSHOT_PATH}" <<'PYPNG'
import os
import sys
from PIL import Image, ImageChops

ppm_path, png_path = sys.argv[1:3]
with Image.open(ppm_path) as source:
    image = source.convert("RGB")
    width, height = image.size
    if width < 640 or height < 480:
        raise SystemExit(f"Screenshot resolution is too small: {width}x{height}")
    flat = Image.new("RGB", image.size, image.getpixel((0, 0)))
    if ImageChops.difference(image, flat).getbbox() is None:
        raise SystemExit("QEMU screenshot is a uniform frame; refusing GUI evidence.")
    luminance_histogram = image.convert("L").histogram()
    total_pixels = width * height
    visible_pixels = sum(luminance_histogram[48:])
    visible_fraction = visible_pixels / total_pixels
    if visible_fraction < 0.01:
        raise SystemExit(
            f"QEMU screenshot is effectively black: only {visible_fraction:.2%} "
            "of pixels have luminance >= 48."
        )
    image.save(png_path, format="PNG", optimize=True)

with Image.open(png_path) as check:
    check.verify()
print(
    f"QEMU GUI screenshot verified: {width}x{height}, "
    f"{os.path.getsize(png_path)} bytes, non-black pixels={visible_fraction:.1%}"
)
PYPNG
sha256sum "${SCREENSHOT_PATH}" > "${SCREENSHOT_PATH}.sha256"

# The serial markers and a visibly rendered (not mostly-black) framebuffer screenshot are mandatory.
for marker in \
  DEVNODE01_BOOT_OK \
  DEVNODE01_DEVICE_NODES_OK \
  DEVNODE01_KASM_GATEWAY_OK \
  DEVNODE01_X11_AUTH_READY \
  DEVNODE01_XORG_OK \
  DEVNODE01_DISPLAY_OUTPUT_OK \
  DEVNODE01_LXDE_STARTING \
  DEVNODE01_LXDE_COMPONENTS_OK \
  DEVNODE01_DESKTOP_READY; do
  grep -q "${marker}" "${LOG_PATH}" || {
    echo "Missing QEMU runtime marker: ${marker}" >&2
    cat "${LOG_PATH}" >&2
    exit 1
  }
done

kill "${QEMU_PID}" 2>/dev/null || true
wait "${QEMU_PID}" 2>/dev/null || true
QEMU_PID=""
echo "QEMU UEFI USB + LXDE desktop screenshot test: PASS (Firefox remains manual)"
echo "Screenshot: ${SCREENSHOT_PATH}"
echo "Screenshot SHA-256: $(cut -d' ' -f1 "${SCREENSHOT_PATH}.sha256")"
