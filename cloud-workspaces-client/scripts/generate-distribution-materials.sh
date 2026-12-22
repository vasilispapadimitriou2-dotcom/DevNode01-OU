#!/usr/bin/env bash
set -Eeuo pipefail
ROOTFS="$1"; DIST_DIR="$2"; WORK_DIR="$3"; PROJECT_DIR="$4"
KERNEL_ARCHIVE="$5"; KERNEL_SIGNATURE="$6"; BUSYBOX_ARCHIVE="$7"; INITRAMFS_ROOT="$8"
for tool in dpkg-query docker tar find sort sha256sum python3; do
  command -v "$tool" >/dev/null 2>&1 || { echo "Missing required command: $tool" >&2; exit 1; }
done
mkdir -p "$DIST_DIR/source-bundle/upstream" "$DIST_DIR/source-bundle/build-inputs"
dpkg-query --admindir="$ROOTFS/var/lib/dpkg" -W -f='${db:Status-Abbrev}\t${binary:Package}\t${Version}\t${Architecture}\t${source:Package}\t${source:Version}\n' > "$DIST_DIR/debian-packages-status.tsv"
python3 - "$DIST_DIR/debian-packages-status.tsv" "$DIST_DIR/debian-packages.tsv" "$DIST_DIR/debian-source-index.tsv" <<'PY'
import csv, sys, urllib.parse
packages, sources = [], {}
for row in csv.reader(open(sys.argv[1], encoding="utf-8"), delimiter="\t"):
    if len(row) != 6 or not row[0].startswith("ii"): continue
    _, binary, version, arch, source, source_version = row
    source = source.strip() or binary.split(":",1)[0]
    source_version = source_version.strip() or version
    if source_version.startswith("(") and source_version.endswith(")"): source_version = source_version[1:-1]
    packages.append((binary,version,arch,source,source_version))
    sources.setdefault((source,source_version),set()).add(binary)
with open(sys.argv[2],"w",encoding="utf-8",newline="") as f:
    w=csv.writer(f,delimiter="\t",lineterminator="\n")
    w.writerow(["binary_package","binary_version","architecture","source_package","source_version"])
    w.writerows(sorted(packages))
with open(sys.argv[3],"w",encoding="utf-8",newline="") as f:
    w=csv.writer(f,delimiter="\t",lineterminator="\n")
    w.writerow(["source_package","source_version","debian_snapshot_source_url","binary_packages"])
    for (name,version),binaries in sorted(sources.items()):
        url="https://snapshot.debian.org/package/{}/{}/".format(urllib.parse.quote(name,safe="+.-"),urllib.parse.quote(version,safe="+:~.-"))
        w.writerow([name,version,url,",".join(sorted(binaries))])
if not packages: raise SystemExit("No installed Debian packages found")
print("Installed packages:",len(packages),"unique source packages:",len(sources))
PY
docker run --rm -v "$ROOTFS:/scan:ro" anchore/syft:v1.58.0 dir:/scan -o spdx-json > "$DIST_DIR/devnode01.spdx.json"
test -s "$DIST_DIR/devnode01.spdx.json"
docker run --rm -v "$INITRAMFS_ROOT:/scan:ro" anchore/syft:v1.58.0 dir:/scan -o spdx-json > "$DIST_DIR/devnode01-initramfs.spdx.json"
test -s "$DIST_DIR/devnode01-initramfs.spdx.json"
(
  cd "$ROOTFS"
  find usr/share/doc -type f -name copyright -print0 | tar --null --files-from=- -czf "$DIST_DIR/debian-copyright-files.tar.gz"
)
if [[ -d "$ROOTFS/usr/share/common-licenses" ]]; then tar -C "$ROOTFS/usr/share" -czf "$DIST_DIR/debian-common-licenses.tar.gz" common-licenses; fi
if [[ -d "$ROOTFS/usr/share/licenses" ]]; then tar -C "$ROOTFS/usr/share" -czf "$DIST_DIR/debian-extra-license-notices.tar.gz" licenses; fi
cp "$WORK_DIR/sources/$KERNEL_ARCHIVE" "$DIST_DIR/source-bundle/upstream/"
cp "$WORK_DIR/sources/$KERNEL_SIGNATURE" "$DIST_DIR/source-bundle/upstream/"
cp "$WORK_DIR/sources/$BUSYBOX_ARCHIVE" "$DIST_DIR/source-bundle/upstream/"
cp "$WORK_DIR/kernel-build/.config" "$DIST_DIR/source-bundle/build-inputs/kernel.config"
cp "$WORK_DIR/busybox-1.38.0/.config" "$DIST_DIR/source-bundle/build-inputs/busybox.config"
cp "$PROJECT_DIR/config/kernel-x86_64.fragment" "$DIST_DIR/source-bundle/build-inputs/"
cp "$PROJECT_DIR/patches/busybox-1.38.0-tc-cbq-uapi.patch" "$DIST_DIR/source-bundle/build-inputs/"
cp "$PROJECT_DIR/scripts/build-raw-image.sh" "$DIST_DIR/source-bundle/build-inputs/"
cp "$PROJECT_DIR/scripts/build-desktop-rootfs.sh" "$DIST_DIR/source-bundle/build-inputs/"
cp "$PROJECT_DIR/scripts/generate-distribution-materials.sh" "$DIST_DIR/source-bundle/build-inputs/"
cp -a "$PROJECT_DIR/gateway" "$DIST_DIR/source-bundle/build-inputs/"
cp "$PROJECT_DIR/THIRD_PARTY_NOTICES.md" "$DIST_DIR/source-bundle/"
cp "$PROJECT_DIR/PUBLIC-EVALUATION-NOTICE.md" "$DIST_DIR/source-bundle/"
cp "$PROJECT_DIR/THIRD_PARTY_NOTICES.md" "$DIST_DIR/"
cp "$PROJECT_DIR/PUBLIC-EVALUATION-NOTICE.md" "$DIST_DIR/"
mkdir -p "$DIST_DIR/source-bundle/grub-source"
cp -a "$DIST_DIR/host-source/." "$DIST_DIR/source-bundle/grub-source/"
test -n "$(find "$DIST_DIR/source-bundle/grub-source" -name '*.dsc' -print -quit)" || { echo "GRUB source package not collected" >&2; exit 1; }
cat > "$DIST_DIR/source-bundle/README.md" <<'README'
This source bundle contains pinned Linux and BusyBox sources, the BusyBox
patch/config, the kernel configuration, DevNode01 build scripts and the local
Kasm client gateway assets, plus the corresponding GNU GRUB source package.
The installed Debian package inventory and exact source package versions are
mapped in the adjacent Debian package indexes. Copyright texts, common license
texts, SPDX inventories and the explicit firmware package/version inventory
are included. Selected non-free-firmware blobs remain subject to their own
file-specific terms. No model weights or local AI inference runtime are part
of this product. This is not legal certification.
README
(
  cd "$DIST_DIR/source-bundle"
  find . -type f -print0 | sort -z | xargs -0 sha256sum > "$DIST_DIR/source-bundle.sha256"
)
tar -C "$DIST_DIR" -czf "$DIST_DIR/source-bundle.tar.gz" source-bundle
sha256sum "$DIST_DIR/source-bundle.tar.gz" > "$DIST_DIR/source-bundle.tar.gz.sha256"
(
 cd "$WORK_DIR/sources"
 sha256sum "$KERNEL_ARCHIVE" "$KERNEL_SIGNATURE" "$BUSYBOX_ARCHIVE"
) > "$DIST_DIR/source-archives.sha256"
cat > "$DIST_DIR/COMPLIANCE-STATUS.md" <<'STATUS'
# Distribution compliance status

The desktop root filesystem uses the pinned Debian Trixie snapshot
20261215T000000Z with the repository components main and non-free-firmware.
The build does not enable contrib or the general non-free component.

Selected binary firmware packages are included for graphics, wireless and
Bluetooth hardware: firmware-amd-graphics, firmware-intel-graphics,
firmware-intel-misc and firmware-iwlwifi. These firmware blobs are not
represented as GPL or generally open-source software. Their applicable
redistribution and attribution terms are package/file-specific; the release
therefore includes Debian copyright files, common license texts, SPDX SBOMs
and an explicit firmware package/version inventory for review.

The Intel graphics stack includes the Linux i915 and xe kernel modules,
Mesa OpenGL and Vulkan (including the ANV Intel Vulkan driver where hardware
is supported), Intel Media Driver and legacy i965 VA-API components. Mesa
contains component-specific licensing; do not infer one blanket license for
the entire graphics stack.

This client image does not bundle an AI model, an inference runtime, API
credentials or an Athena server. Athena is intended to run as a separate,
authenticated Kasm Workspace workload. Third-party components retain their
own licenses and require file-level review before redistribution.

The build emits SPDX inventories for the Debian root filesystem, early
initramfs and UEFI boot media, installed-package/source indexes, Debian
copyright archives, common license texts, a pinned upstream source bundle
and checksums. These are technical records, not legal certification.
STATUS
for pkg in firmware-amd-graphics firmware-intel-graphics firmware-intel-misc firmware-iwlwifi; do
  dpkg-query --admindir="$ROOTFS/var/lib/dpkg" -W -f='${binary:Package}\t${Version}\t${Section}\t${source:Package}\t${source:Version}\n' "$pkg"
done > "$DIST_DIR/firmware-packages.tsv"
printf 'Installed Debian packages: %s\n' "$(($(wc -l < "$DIST_DIR/debian-packages.tsv") - 1))" > "$DIST_DIR/compliance-summary.txt"
printf 'Unique Debian source packages: %s\n' "$(($(wc -l < "$DIST_DIR/debian-source-index.tsv") - 1))" >> "$DIST_DIR/compliance-summary.txt"
printf 'Debian components: main, non-free-firmware\n' >> "$DIST_DIR/compliance-summary.txt"
printf 'Selected firmware package inventory: firmware-packages.tsv (per-package terms in Debian copyright archive)\n' >> "$DIST_DIR/compliance-summary.txt"
echo "[compliance] SPDX SBOM, package/source indexes and client source bundle generated."
