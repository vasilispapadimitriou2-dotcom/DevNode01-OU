#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd -- "${SCRIPT_DIR}/.." && pwd)"
WORK_DIR="${WORK_DIR:-${PROJECT_DIR}/.build}"
DIST_DIR="${DIST_DIR:-${PROJECT_DIR}/dist}"
JOBS="${JOBS:-2}"
RELEASE="0.1.0-alpha.9"
KERNEL_VERSION="6.18.68"
BUSYBOX_VERSION="1.38.0"
BUSYBOX_SHA256="34f9ea6ff8636f2c9241153b9114eefa9e65674a45318ae1ef95bb5f31c53bb2"
KERNEL_FINGERPRINT="647F28654894E3BD457199BE38DBBDC86092693E"
KERNEL_ARCHIVE="linux-${KERNEL_VERSION}.tar.xz"
KERNEL_SIGNATURE="linux-${KERNEL_VERSION}.tar.sign"
BUSYBOX_ARCHIVE="busybox-${BUSYBOX_VERSION}.tar.bz2"
DEVNODE01_PORTAL_URL="https://devnode01.papadimitriou.pro"
WORKSPACES_PORTAL_URL="https://workspaces.devnode01.eu"

mkdir -p "${WORK_DIR}/sources" "${WORK_DIR}/kernel-build" "${WORK_DIR}/rootfs" "${WORK_DIR}/iso-root" "${DIST_DIR}"
WORK_DIR="$(cd -- "${WORK_DIR}" && pwd)"
DIST_DIR="$(cd -- "${DIST_DIR}" && pwd)"
require_command() {
  command -v "$1" >/dev/null 2>&1 || { echo "Missing required command: $1" >&2; exit 1; }
}
for tool in curl xz tar make gcc musl-gcc gpg awk cpio gzip grub-mkstandalone grub-file sha256sum ldd debootstrap mksquashfs chroot patch stat truncate du parted losetup partprobe udevadm depmod mkfs.vfat mount mountpoint umount fsck.vfat sudo sleep sync python3 zip docker; do
  require_command "$tool"
done

echo "[1/10] Downloading pinned upstream source archives"
cd "${WORK_DIR}/sources"
if [[ ! -s "${KERNEL_ARCHIVE}" ]]; then curl --fail --location --retry 3 --output "${KERNEL_ARCHIVE}" "https://cdn.kernel.org/pub/linux/kernel/v6.x/${KERNEL_ARCHIVE}"; fi
if [[ ! -s "${KERNEL_SIGNATURE}" ]]; then curl --fail --location --retry 3 --output "${KERNEL_SIGNATURE}" "https://cdn.kernel.org/pub/linux/kernel/v6.x/${KERNEL_SIGNATURE}"; fi
if [[ ! -s "${BUSYBOX_ARCHIVE}" ]]; then curl --fail --location --retry 3 --output "${BUSYBOX_ARCHIVE}" "https://busybox.net/downloads/${BUSYBOX_ARCHIVE}"; fi
echo "${BUSYBOX_SHA256}  ${BUSYBOX_ARCHIVE}" | sha256sum --check -

echo "[2/10] Verifying the official Linux kernel signature"
gpg --batch --keyserver hkps://keyserver.ubuntu.com --recv-keys "${KERNEL_FINGERPRINT}"
ACTUAL_FINGERPRINT="$(gpg --batch --with-colons --fingerprint "${KERNEL_FINGERPRINT}" | awk -F: '$1 == "fpr" { print $10; exit }')"
if [[ "${ACTUAL_FINGERPRINT}" != "${KERNEL_FINGERPRINT}" ]]; then echo "Unexpected kernel signing key fingerprint: ${ACTUAL_FINGERPRINT}" >&2; exit 1; fi
xz --decompress --stdout "${KERNEL_ARCHIVE}" | gpg --batch --verify "${KERNEL_SIGNATURE}" -

echo "[3/10] Extracting source archives"
rm -rf "${WORK_DIR}/linux-${KERNEL_VERSION}" "${WORK_DIR}/busybox-${BUSYBOX_VERSION}"
tar -xJf "${KERNEL_ARCHIVE}" -C "${WORK_DIR}"
tar -xjf "${BUSYBOX_ARCHIVE}" -C "${WORK_DIR}"
KERNEL_SRC="${WORK_DIR}/linux-${KERNEL_VERSION}"
BUSYBOX_SRC="${WORK_DIR}/busybox-${BUSYBOX_VERSION}"
patch --directory="${BUSYBOX_SRC}" --strip=1 < "${PROJECT_DIR}/patches/busybox-1.38.0-tc-cbq-uapi.patch"

echo "[4/10] Configuring and building the DevNode01 kernel"
KERNEL_BUILD="${WORK_DIR}/kernel-build"
make -C "${KERNEL_SRC}" O="${KERNEL_BUILD}" x86_64_defconfig
(
  cd "${KERNEL_SRC}"
  ./scripts/kconfig/merge_config.sh -O "${KERNEL_BUILD}" "${KERNEL_BUILD}/.config" "${PROJECT_DIR}/config/kernel-x86_64.fragment"
)
"${KERNEL_SRC}/scripts/config" --file "${KERNEL_BUILD}/.config" \
  --set-str LOCALVERSION "-devnode01" --disable LOCALVERSION_AUTO --disable DEBUG_INFO \
  --disable DEBUG_INFO_DWARF5 --disable DEBUG_INFO_DWARF_TOOLCHAIN_DEFAULT
make -C "${KERNEL_SRC}" O="${KERNEL_BUILD}" olddefconfig
for option in CONFIG_DRM_I915 CONFIG_DRM_XE; do
  grep -q "^${option}=m$" "${KERNEL_BUILD}/.config" || {
    echo "Required Intel graphics kernel module ${option}=m was not enabled." >&2
    exit 1
  }
done
for option in CONFIG_DRM_AMDGPU CONFIG_DRM_AMD_DC CONFIG_DRM_VIRTIO_GPU; do
  grep -q "^${option}=y$" "${KERNEL_BUILD}/.config" || {
    echo "Required built-in display support ${option}=y was not enabled." >&2
    exit 1
  }
done
make -C "${KERNEL_SRC}" O="${KERNEL_BUILD}" -j"${JOBS}" bzImage
KERNEL_IMAGE="${KERNEL_BUILD}/arch/x86/boot/bzImage"
test -s "${KERNEL_IMAGE}"

echo "[5/10] Building static BusyBox userspace with musl"
make -C "${BUSYBOX_SRC}" defconfig
# DevNode01 uses kernel/init console handling directly. Keyboard and VT diagnostic
# applets are optional; showkey requires linux/kd.h, which is absent on some runners.
if grep -q '^CONFIG_KBD_MODE=y' "${BUSYBOX_SRC}/.config"; then
  sed -i 's/^CONFIG_KBD_MODE=y/# CONFIG_KBD_MODE is not set/' "${BUSYBOX_SRC}/.config"
fi
for option in IP UDHCPC WGET MOUNT SWITCH_ROOT MDEV; do
  if grep -q "^# CONFIG_${option} is not set" "${BUSYBOX_SRC}/.config"; then
    sed -i "s/^# CONFIG_${option} is not set/CONFIG_${option}=y/" "${BUSYBOX_SRC}/.config"
  elif ! grep -q "^CONFIG_${option}=y" "${BUSYBOX_SRC}/.config"; then
    echo "Could not enable BusyBox ${option}" >&2
    exit 1
  fi
done
if grep -q '^# CONFIG_STATIC is not set' "${BUSYBOX_SRC}/.config"; then
  sed -i 's/^# CONFIG_STATIC is not set/CONFIG_STATIC=y/' "${BUSYBOX_SRC}/.config"
elif ! grep -q '^CONFIG_STATIC=y' "${BUSYBOX_SRC}/.config"; then echo "Could not enable static BusyBox build" >&2; exit 1; fi
make -C "${BUSYBOX_SRC}" CC=musl-gcc oldconfig </dev/null
grep -q '^CONFIG_STATIC=y' "${BUSYBOX_SRC}/.config"
make -C "${BUSYBOX_SRC}" CC=musl-gcc oldconfig </dev/null
# Console VT-management applets are not required: DevNode01 uses kernel/init console handling directly.
# Disable them to avoid depending on optional VT UAPI headers in the Ubuntu runner.
# DevNode01 also supplies its own PID 1, so BusyBox run-init is unnecessary.
# Its setpriv capability extension is optional and pulls in linux/capability.h,
# which is outside musl's isolated include tree on Ubuntu runners.
for option in LOADFONT LOADKMAP DUMPKMAP SETFONT OPENVT CHVT DEALLOCVT FGCONSOLE SETCONSOLE SHOWKEY INIT LINUXRC RUN_INIT FEATURE_SETPRIV_CAPABILITIES; do
  sed -i "s/^CONFIG_${option}=y/# CONFIG_${option} is not set/" "${BUSYBOX_SRC}/.config"
done
# BusyBox init/linuxrc require VT headers; run-init/setpriv capabilities are not
# needed because DevNode01 provides its own init and does not use those applets.
if grep -Eq "^CONFIG_(INIT|LINUXRC|RUN_INIT|FEATURE_SETPRIV_CAPABILITIES)=y$" "${BUSYBOX_SRC}/.config"; then
  echo "Unused BusyBox init/run-init/capability features must remain disabled." >&2
  exit 1
fi
if grep -q "^# CONFIG_FEATURE_MOUNT_LOOP is not set" "${BUSYBOX_SRC}/.config"; then
  sed -i "s/^# CONFIG_FEATURE_MOUNT_LOOP is not set/CONFIG_FEATURE_MOUNT_LOOP=y/" "${BUSYBOX_SRC}/.config"
fi
make -C "${BUSYBOX_SRC}" -j"${JOBS}" CC="musl-gcc -idirafter /usr/include -idirafter /usr/include/x86_64-linux-gnu"
BUSYBOX_INSTALL="${WORK_DIR}/busybox-install"
rm -rf "${BUSYBOX_INSTALL}"; mkdir -p "${BUSYBOX_INSTALL}"
make -C "${BUSYBOX_SRC}" CONFIG_PREFIX="${BUSYBOX_INSTALL}" install
ROOTFS="${WORK_DIR}/rootfs"
bash "${PROJECT_DIR}/scripts/build-desktop-rootfs.sh" "${ROOTFS}"

# Install the full set of kernel modules from x86_64_defconfig so udev can
# autoload hardware drivers for GPUs, NICs, Wi-Fi, audio and storage controllers.
# Boot-critical USB/storage/filesystem drivers remain built into the kernel.
KERNEL_RELEASE="$(make -s -C "${KERNEL_SRC}" O="${KERNEL_BUILD}" kernelrelease)"
echo "[5/10] Building and installing optional generic hardware driver modules (${KERNEL_RELEASE})"
make -C "${KERNEL_SRC}" O="${KERNEL_BUILD}" -j"${JOBS}" modules
make -C "${KERNEL_SRC}" O="${KERNEL_BUILD}" modules_install INSTALL_MOD_PATH="${ROOTFS}"
depmod -b "${ROOTFS}" "${KERNEL_RELEASE}"
test -s "${ROOTFS}/lib/modules/${KERNEL_RELEASE}/modules.dep"
echo "Installed kernel modules: $(find "${ROOTFS}/lib/modules/${KERNEL_RELEASE}" -type f -name '*.ko*' | wc -l)"

echo "[6/10] Installing the hosted Kasm client gateway and local diagnostics"
install -D -m 0644 "${PROJECT_DIR}/gateway/index.html" "${ROOTFS}/usr/share/devnode01/gateway/index.html"
install -D -m 0644 "${PROJECT_DIR}/gateway/gateway.css" "${ROOTFS}/usr/share/devnode01/gateway/gateway.css"
install -D -m 0644 "${PROJECT_DIR}/gateway/gateway.js" "${ROOTFS}/usr/share/devnode01/gateway/gateway.js"
install -D -m 0755 "${PROJECT_DIR}/initramfs/usr/sbin/devnode-ui" "${ROOTFS}/usr/sbin/devnode-ui"
install -D -m 0755 "${PROJECT_DIR}/initramfs/usr/sbin/devnode-tools" "${ROOTFS}/usr/sbin/devnode-tools"
install -D -m 0755 "${PROJECT_DIR}/initramfs/usr/share/udhcpc/default.script" "${ROOTFS}/usr/share/udhcpc/default.script"
test -s /etc/ssl/certs/ca-certificates.crt
install -D -m 0644 /etc/ssl/certs/ca-certificates.crt "${ROOTFS}/etc/ssl/certs/ca-certificates.crt"
install -D -m 0755 "${PROJECT_DIR}/desktop/root-init" "${ROOTFS}/sbin/init"
install -D -m 0755 "${PROJECT_DIR}/desktop/session.sh" "${ROOTFS}/usr/local/bin/devnode-session"
install -D -m 0755 "${PROJECT_DIR}/desktop/launch-kasm-browser.sh" "${ROOTFS}/usr/local/bin/devnode01-launch-browser"
install -D -m 0644 "${PROJECT_DIR}/desktop/README.md" "${ROOTFS}/usr/share/doc/devnode01/client-runtime.md"
printf 'Product: DevNode01 OS - Cloud Workspaces Client\\nDevNode01 Portal: %s\\nCloud Workspaces Portal: %s\\nEdition: x86_64 UEFI Live USB\\nLocal AI: not included\\nAthena AI: delivered inside a separately managed Kasm Workspace\\n' "${DEVNODE01_PORTAL_URL}" "${WORKSPACES_PORTAL_URL}" > "${DIST_DIR}/kasm-client-config.txt"

echo "[8/10] Assembling the read-only desktop root and RAM overlay initramfs"
install -D -m 0755 "${PROJECT_DIR}/initramfs/usr/sbin/devnode-hwdiag" "${ROOTFS}/usr/sbin/devnode-hwdiag"
install -D -m 0644 "${PROJECT_DIR}/initramfs/etc/os-release" "${ROOTFS}/etc/os-release"
install -D -m 0644 "${PROJECT_DIR}/initramfs/etc/issue" "${ROOTFS}/etc/issue"
mkdir -p "${ROOTFS}/usr/share/licenses/linux" "${ROOTFS}/usr/share/licenses/busybox" "${ROOTFS}/usr/share/licenses/devnode01" "${ROOTFS}/usr/share/licenses/musl"
install -m 0644 "${KERNEL_SRC}/COPYING" "${ROOTFS}/usr/share/licenses/linux/COPYING"
if [[ -f "${BUSYBOX_SRC}/LICENSE" ]]; then install -m 0644 "${BUSYBOX_SRC}/LICENSE" "${ROOTFS}/usr/share/licenses/busybox/LICENSE"; elif [[ -f "${BUSYBOX_SRC}/COPYING" ]]; then install -m 0644 "${BUSYBOX_SRC}/COPYING" "${ROOTFS}/usr/share/licenses/busybox/COPYING"; fi
if [[ -f "${BUSYBOX_SRC}/archival/libarchive/bz/LICENSE" ]]; then install -m 0644 "${BUSYBOX_SRC}/archival/libarchive/bz/LICENSE" "${ROOTFS}/usr/share/licenses/busybox/BZIP2-LICENSE"; fi
if [[ -f /usr/share/doc/musl/copyright ]]; then install -m 0644 /usr/share/doc/musl/copyright "${ROOTFS}/usr/share/licenses/musl/COPYRIGHT"; fi
install -m 0644 "${PROJECT_DIR}/PUBLIC-EVALUATION-NOTICE.md" "${ROOTFS}/usr/share/licenses/devnode01/PUBLIC-EVALUATION-NOTICE.md"
install -m 0644 "${PROJECT_DIR}/THIRD_PARTY_NOTICES.md" "${ROOTFS}/usr/share/licenses/devnode01/THIRD_PARTY_NOTICES.md"
ln -sf /usr/share/licenses/devnode01/PUBLIC-EVALUATION-NOTICE.md "${ROOTFS}/PUBLIC-EVALUATION-NOTICE.md"
INITRAMFS_ROOT="${WORK_DIR}/initramfs-root"
ISO_ROOT="${WORK_DIR}/iso-root"
rm -rf "${INITRAMFS_ROOT}" "${ISO_ROOT}"
mkdir -p "${INITRAMFS_ROOT}" "${ISO_ROOT}/boot/grub" "${ISO_ROOT}/LICENSES"
cp -a "${BUSYBOX_INSTALL}/." "${INITRAMFS_ROOT}/"
# Intel Bluetooth controllers request firmware during kernel driver probing,
# before the real SquashFS root is mounted. Include the small Intel Bluetooth
# firmware set in the initramfs so btusb does not fail during early boot.
INTEL_FIRMWARE_DIR="${ROOTFS}/usr/lib/firmware/intel"
if [[ ! -d "${INTEL_FIRMWARE_DIR}" ]]; then
  INTEL_FIRMWARE_DIR="${ROOTFS}/lib/firmware/intel"
fi
INTEL_BT_FIRMWARE_COUNT=0
for firmware in "${INTEL_FIRMWARE_DIR}"/ibt-*.sfi "${INTEL_FIRMWARE_DIR}"/ibt-*.ddc; do
  [[ -s "${firmware}" ]] || continue
  install -D -m 0644 "${firmware}" "${INITRAMFS_ROOT}/lib/firmware/intel/$(basename "${firmware}")"
  INTEL_BT_FIRMWARE_COUNT=$((INTEL_BT_FIRMWARE_COUNT + 1))
done
if [[ -s "${INITRAMFS_ROOT}/lib/firmware/intel/ibt-11-5.sfi" ]]; then
  echo "Included ${INTEL_BT_FIRMWARE_COUNT} optional Intel Bluetooth firmware files in initramfs."
else
  echo "WARNING: optional Intel Bluetooth firmware is unavailable; Bluetooth may be disabled, but boot will continue."
fi

# Debian Trixie installs IWLWIFI firmware as /usr/lib/firmware/iwlwifi-*.ucode
# (and optional .pnvm files), not inside an iwlwifi/ subdirectory. The driver
# is built into this kernel, so stage those files in the early initramfs.
INTEL_WIFI_FIRMWARE_ROOT="${ROOTFS}/usr/lib/firmware"
if [[ ! -d "${INTEL_WIFI_FIRMWARE_ROOT}" ]]; then
  INTEL_WIFI_FIRMWARE_ROOT="${ROOTFS}/lib/firmware"
fi
INTEL_WIFI_FIRMWARE_FILES=(
  "${INTEL_WIFI_FIRMWARE_ROOT}"/iwlwifi-*.ucode
  "${INTEL_WIFI_FIRMWARE_ROOT}"/iwlwifi-*.pnvm
)
INTEL_WIFI_FIRMWARE_COUNT=0
for firmware in "${INTEL_WIFI_FIRMWARE_FILES[@]}"; do
  [[ -s "${firmware}" ]] || continue
  install -D -m 0644 "${firmware}" "${INITRAMFS_ROOT}/lib/firmware/$(basename "${firmware}")"
  INTEL_WIFI_FIRMWARE_COUNT=$((INTEL_WIFI_FIRMWARE_COUNT + 1))
done
if [[ "${INTEL_WIFI_FIRMWARE_COUNT}" -eq 0 ]]; then
  echo "Required Intel IWLWIFI firmware files (iwlwifi-*.ucode) are missing from the desktop rootfs." >&2
  exit 1
fi
echo "Included ${INTEL_WIFI_FIRMWARE_COUNT} Intel Wi-Fi firmware files in /lib/firmware in the early initramfs for the built-in IWLWIFI driver."

# AMDGPU and Radeon are built into this kernel, so their firmware must be
# available from the initramfs before the SquashFS root is mounted.
GPU_FIRMWARE_SOURCE="${ROOTFS}/usr/lib/firmware"
if [[ ! -d "${GPU_FIRMWARE_SOURCE}" ]]; then GPU_FIRMWARE_SOURCE="${ROOTFS}/lib/firmware"; fi
GPU_FIRMWARE_FILE_COUNT=0
for vendor in amdgpu radeon; do
  source_dir="${GPU_FIRMWARE_SOURCE}/${vendor}"
  if [[ -d "${source_dir}" ]]; then
    install -d -m 0755 "${INITRAMFS_ROOT}/lib/firmware/${vendor}"
    cp -a "${source_dir}/." "${INITRAMFS_ROOT}/lib/firmware/${vendor}/"
    vendor_count="$(find "${INITRAMFS_ROOT}/lib/firmware/${vendor}" -type f | wc -l)"
    GPU_FIRMWARE_FILE_COUNT=$((GPU_FIRMWARE_FILE_COUNT + vendor_count))
  fi
done
if [[ "${GPU_FIRMWARE_FILE_COUNT}" -eq 0 ]]; then
  echo "Required AMDGPU/Radeon firmware is missing from the desktop rootfs." >&2
  exit 1
fi

# HP t630: AMD GX-420GI / Carrizo Radeon R7E. The AMDGPU driver is built in,
# so these firmware blobs must be present in the early initramfs before root switch.
for firmware in carrizo_ce.bin carrizo_me.bin carrizo_mec.bin carrizo_mec2.bin carrizo_pfp.bin carrizo_rlc.bin carrizo_sdma.bin carrizo_sdma1.bin; do
  if [[ ! -s "${GPU_FIRMWARE_SOURCE}/amdgpu/${firmware}" || ! -s "${INITRAMFS_ROOT}/lib/firmware/amdgpu/${firmware}" ]]; then
    echo "Required HP t630 Carrizo GPU firmware is missing from initramfs: ${firmware}" >&2
    exit 1
  fi
done
echo "Included ${GPU_FIRMWARE_FILE_COUNT} AMDGPU/Radeon firmware files in initramfs."
echo "HP t630 Carrizo Radeon R7E early firmware preflight: PASS."
install -D -m 0755 "${PROJECT_DIR}/initramfs/init" "${INITRAMFS_ROOT}/init"
sudo chown -R root:root "${ROOTFS}"
sudo chown -R 1000:1000 "${ROOTFS}/home/devnode"
sudo mksquashfs "${ROOTFS}" "${ISO_ROOT}/boot/rootfs.squashfs" -noappend -comp zstd -Xcompression-level 9
sudo chown "$(id -u):$(id -g)" "${ISO_ROOT}/boot/rootfs.squashfs"
sudo chroot "${ROOTFS}" /usr/bin/dpkg-query -W -f='${binary:Package} ${Version}\n' > "${DIST_DIR}/desktop-packages.txt"
cp "${KERNEL_BUILD}/.config" "${DIST_DIR}/kernel-x86_64.config"
cp "${BUSYBOX_SRC}/.config" "${DIST_DIR}/busybox.config"
bash "${PROJECT_DIR}/scripts/generate-distribution-materials.sh" "${ROOTFS}" "${DIST_DIR}" "${WORK_DIR}" "${PROJECT_DIR}" "${KERNEL_ARCHIVE}" "${KERNEL_SIGNATURE}" "${BUSYBOX_ARCHIVE}" "${INITRAMFS_ROOT}"
install -m 0644 "${KERNEL_IMAGE}" "${ISO_ROOT}/boot/vmlinuz"
(
  cd "${INITRAMFS_ROOT}"
  # Use canonical archive paths (init, bin/..., boot/...) rather than ./-prefixed
  # names. This makes the kernel's rdinit=/init lookup unambiguous.
  find . -mindepth 1 -printf '%P\0' | LC_ALL=C sort -z | cpio --null --create --format=newc --quiet | gzip -1
) > "${ISO_ROOT}/boot/initramfs.cpio.gz"
gzip --test "${ISO_ROOT}/boot/initramfs.cpio.gz"
INITRAMFS_SIZE_BYTES="$(stat -c '%s' "${ISO_ROOT}/boot/initramfs.cpio.gz")"
if [[ "${INITRAMFS_SIZE_BYTES}" -gt 134217728 ]]; then
  echo "Initramfs is unexpectedly large (${INITRAMFS_SIZE_BYTES} bytes); keep the SquashFS root outside the initramfs." >&2
  exit 1
fi
INIT_CHECK="${WORK_DIR}/initramfs-check"
INITRAMFS_LIST="${WORK_DIR}/initramfs-archive.list"
rm -rf "${INIT_CHECK}"; mkdir -p "${INIT_CHECK}"
gzip --decompress --stdout "${ISO_ROOT}/boot/initramfs.cpio.gz" | cpio --list --quiet > "${INITRAMFS_LIST}"
if ! grep -Fxq 'init' "${INITRAMFS_LIST}"; then
  echo "Initramfs archive is missing the root-level init executable." >&2
  echo "Archive entries:" >&2
  cat "${INITRAMFS_LIST}" >&2
  exit 1
fi
if grep -Fq 'rootfs.squashfs' "${INITRAMFS_LIST}"; then
  echo "The large SquashFS root must remain outside the initramfs on the ISO boot media." >&2
  exit 1
fi
(
  cd "${INIT_CHECK}"
  gzip --decompress --stdout "${ISO_ROOT}/boot/initramfs.cpio.gz" | cpio --quiet --extract --no-absolute-filenames init
)
if [[ ! -x "${INIT_CHECK}/init" ]] || ! cmp -s "${INIT_CHECK}/init" "${PROJECT_DIR}/initramfs/init"; then
  echo "Initramfs archive does not contain the expected executable /init." >&2
  exit 1
fi
cp "${INITRAMFS_LIST}" "${DIST_DIR}/initramfs-archive.list"
sha256sum "${ISO_ROOT}/boot/rootfs.squashfs" > "${DIST_DIR}/rootfs.squashfs.sha256"
install -m 0644 "${PROJECT_DIR}/grub/grub.cfg" "${ISO_ROOT}/boot/grub/grub.cfg"
install -D -m 0644 "${PROJECT_DIR}/gateway/index.html" "${ISO_ROOT}/devnode01/gateway/index.html"
install -D -m 0644 "${PROJECT_DIR}/gateway/gateway.css" "${ISO_ROOT}/devnode01/gateway/gateway.css"
install -D -m 0644 "${PROJECT_DIR}/gateway/gateway.js" "${ISO_ROOT}/devnode01/gateway/gateway.js"
if [[ -f /usr/share/doc/grub-common/copyright ]]; then install -m 0644 /usr/share/doc/grub-common/copyright "${ISO_ROOT}/LICENSES/grub-common-copyright"; fi

echo "[9/10] Creating x86_64 UEFI-only raw USB disk image"
# Preserve requested build metadata before removing temporary compiler trees.
cp "${KERNEL_BUILD}/.config" "${DIST_DIR}/kernel-x86_64.config"
cp "${BUSYBOX_SRC}/.config" "${DIST_DIR}/busybox.config"
(cd "${WORK_DIR}/sources" && sha256sum "${KERNEL_ARCHIVE}" "${KERNEL_SIGNATURE}" "${BUSYBOX_ARCHIVE}") > "${DIST_DIR}/source-archives.sha256"

# The compressed rootfs is now a separate ISO file; the small initramfs
# contains only BusyBox and /init. Drop unpacked rootfs and compiler sources.
sudo rm -rf "${ROOTFS}"
rm -rf "${KERNEL_SRC}" "${KERNEL_BUILD}" \
  "${BUSYBOX_SRC}" "${BUSYBOX_INSTALL}" \
  "${WORK_DIR}/sources" "${INIT_CHECK}"

IMAGE_PATH="${DIST_DIR}/devnode01-usb-x86_64-${RELEASE}.img"
EFI_EXECUTABLE="${WORK_DIR}/BOOTX64.EFI"
MOUNT_DIR="$(mktemp -d "${TMPDIR:-/tmp}/devnode01-image.XXXXXX")"
LOOP_DEVICE=""
PARTITION=""

cleanup_image() {
  set +e
  if mountpoint -q "${MOUNT_DIR}"; then sudo umount "${MOUNT_DIR}"; fi
  if [[ -n "${LOOP_DEVICE}" ]]; then sudo losetup -d "${LOOP_DEVICE}"; fi
  rmdir "${MOUNT_DIR}" 2>/dev/null || true
}
trap cleanup_image EXIT

# Create a self-contained x86_64 UEFI GRUB application for removable media.
GRUB_UEFI_MODULES="boot linux normal configfile search search_fs_file search_fs_uuid part_gpt part_msdos fat ext2 echo test ls cat reboot halt efi_gop efi_uga video all_video gfxterm"
grub-mkstandalone \
  --format=x86_64-efi \
  --output="${EFI_EXECUTABLE}" \
  --modules="${GRUB_UEFI_MODULES}" \
  "boot/grub/grub.cfg=${PROJECT_DIR}/grub/grub.cfg"
test -s "${EFI_EXECUTABLE}"
grub-file --is-x86_64-efi "${EFI_EXECUTABLE}"

# FAT32 cannot store one file of 4 GiB or larger.
ROOTFS_BYTES="$(stat -c '%s' "${ISO_ROOT}/boot/rootfs.squashfs")"
if [[ "${ROOTFS_BYTES}" -ge 4294967295 ]]; then
  echo "SquashFS exceeds the FAT32 per-file limit; a separate data partition is required." >&2
  exit 1
fi

PAYLOAD_BYTES="$(du -sb "${ISO_ROOT}" | awk '{print $1}')"
IMAGE_MIB=$(( (PAYLOAD_BYTES + 512 * 1024 * 1024 + 1048575) / 1048576 ))
if [[ "${IMAGE_MIB}" -lt 2048 ]]; then IMAGE_MIB=2048; fi
echo "[USB image] Creating ${IMAGE_PATH} (${IMAGE_MIB} MiB)"
rm -f "${IMAGE_PATH}"
truncate -s "${IMAGE_MIB}M" "${IMAGE_PATH}"

# A single GPT EFI System Partition (FAT32) carries all Live files and the
# UEFI fallback loader. No Legacy BIOS boot sector or GRUB target is installed.
parted --script "${IMAGE_PATH}" mklabel gpt
parted --script "${IMAGE_PATH}" mkpart primary fat32 1MiB 100%
parted --script "${IMAGE_PATH}" set 1 esp on

LOOP_DEVICE="$(sudo losetup --find --show --partscan "${IMAGE_PATH}")"
sudo partprobe "${LOOP_DEVICE}" || true
sudo udevadm settle || true
PARTITION="${LOOP_DEVICE}p1"
for attempt in $(seq 1 40); do
  [[ -b "${PARTITION}" ]] && break
  sleep 0.25
done
if [[ ! -b "${PARTITION}" ]]; then
  echo "GPT EFI partition device did not appear for ${LOOP_DEVICE}." >&2
  parted --script "${IMAGE_PATH}" print >&2 || true
  exit 1
fi

sudo mkfs.vfat -F 32 -n DEVNODE01 "${PARTITION}"
sudo mount -t vfat "${PARTITION}" "${MOUNT_DIR}"
# FAT32 has no Unix ownership metadata. Copy file contents, not source owners.
sudo cp -rL "${ISO_ROOT}/." "${MOUNT_DIR}/"
sudo install -D -m 0644 "${EFI_EXECUTABLE}" "${MOUNT_DIR}/EFI/BOOT/BOOTX64.EFI"
docker run --rm -v "${MOUNT_DIR}:/scan:ro" anchore/syft:v1.58.0 dir:/scan -o spdx-json > "${DIST_DIR}/devnode01-boot-media.spdx.json"
test -s "${DIST_DIR}/devnode01-boot-media.spdx.json"
sudo touch "${MOUNT_DIR}/.devnode01-live"
test -s "${MOUNT_DIR}/boot/vmlinuz"
test -s "${MOUNT_DIR}/boot/initramfs.cpio.gz"
test -s "${MOUNT_DIR}/boot/rootfs.squashfs"
test -s "${MOUNT_DIR}/EFI/BOOT/BOOTX64.EFI"
sync
sudo umount "${MOUNT_DIR}"
sudo fsck.vfat -n "${PARTITION}"
parted --script "${IMAGE_PATH}" print > "${DIST_DIR}/usb-image-layout.txt"
sudo losetup -d "${LOOP_DEVICE}"
LOOP_DEVICE=""

cat >> "${DIST_DIR}/usb-image-layout.txt" <<LAYOUT

Image: $(basename "${IMAGE_PATH}")
Partition table: GPT with protective MBR
Partition 1: EFI System Partition (GPT type EF00), FAT32, label DEVNODE01
UEFI: removable boot path EFI/BOOT/BOOTX64.EFI (standalone x86_64 GRUB)
Legacy BIOS: unsupported; no BIOS bootloader installed
Live media marker: /.devnode01-live
Live root: read-only SquashFS file at /boot/rootfs.squashfs
Session storage: tmpfs OverlayFS; no installer
Image size: ${IMAGE_MIB} MiB
LAYOUT

# Shared validator avoids byte-order drift between build and smoke test.
python3 "${PROJECT_DIR}/scripts/validate-raw-gpt.py" "${IMAGE_PATH}"

cat > "${DIST_DIR}/build-info.txt" <<INFO
Product: DevNode01 OS - Cloud Workspaces Client
Company: DevNode01 OÜ
DevNode01 portal: ${DEVNODE01_PORTAL_URL}
Cloud Workspaces portal: ${WORKSPACES_PORTAL_URL}
Release: ${RELEASE}
Edition target: x86_64 PC Cloud Workspaces client; non-installable RAM session
Firmware target: x86_64 UEFI only; Legacy BIOS unsupported
Boot format: raw disk image (.img), GPT, one FAT32 EFI System Partition
Architecture: x86_64
Kernel: Linux ${KERNEL_VERSION} (signature verified; signer fingerprint ${KERNEL_FINGERPRINT})
BusyBox: ${BUSYBOX_VERSION} (static musl build)
BusyBox patch: omit legacy CBQ parsing when Linux UAPI headers lack CBQ definitions
Athena: not included locally; hosted as a separate Kasm Workspace application
Driver policy: boot-critical USB/storage/filesystem drivers are built in; Intel i915/Xe and other optional x86_64 drivers are installed as modules and autoloaded by udev; AMD/ATI GPU firmware and Intel Wi-Fi firmware are copied into initramfs for built-in drivers; Intel GPU firmware remains in the live root for modular i915/Xe drivers
Desktop: Xorg + standard LXDE session (Openbox-LXDE, LXPanel, PCManFM) + Firefox ESR; NetworkManager for Ethernet and Wi-Fi
Entry point 1: https://devnode01.papadimitriou.pro
Entry point 2: https://workspaces.devnode01.eu
AMD graphics: Carrizo Radeon R7E firmware staged in early initramfs for HP t630; XRandR verifies active monitor mode before desktop-ready
Software Center: not included; hosted applications run inside Kasm Workspaces
Desktop UI: local static HTML/CSS/JavaScript gateway; no local application server
Desktop telemetry: read-only local diagnostics; no cloud reporting
Application launch: remote workspaces are launched in Kasm; no local application installation mechanism
Kasm gateway UI: static local assets; portal opens over HTTPS
Local AI/API services: none; no model weights, API keys or inference server in the Live root
Root filesystem: read-only SquashFS on the FAT32 USB partition, loop-mounted with a tmpfs OverlayFS upper layer; all session changes are volatile
Base components: custom DevNode01 kernel/init/UI with Debian Trixie main and non-free-firmware snapshot packages for desktop, graphics acceleration and hardware support
Intel graphics: i915 + Xe kernel modules, Mesa OpenGL/Vulkan ANV, Intel Media Driver + legacy i965 VA-API; Vulkan hardware support depends on GPU generation
Debian package snapshot: 20261215T000000Z
Installer: omitted; this product image has no install path and performs no disk writes
Image purpose: non-installable x86_64 UEFI client gateway for hosted Kasm Workspaces; session changes are RAM-only
Build UTC: $(date -u --iso-8601=seconds)
INFO

(
  cd "${DIST_DIR}"
  sha256sum "$(basename "${IMAGE_PATH}")" > "$(basename "${IMAGE_PATH}").sha256"
  zip -q -6 "$(basename "${IMAGE_PATH}").zip" "$(basename "${IMAGE_PATH}")"
  sha256sum "$(basename "${IMAGE_PATH}").zip" > "$(basename "${IMAGE_PATH}").zip.sha256"
)
echo "Build completed:"
ls -lh "${IMAGE_PATH}" "${IMAGE_PATH}.sha256" "${DIST_DIR}/usb-image-layout.txt" "${DIST_DIR}/build-info.txt"
