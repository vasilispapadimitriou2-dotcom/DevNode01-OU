#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
BUILD_DIR="$(cd -- "$SCRIPT_DIR/.." && pwd)"
OUT="$BUILD_DIR/output"
SRC="$BUILD_DIR/work/linux"
KERNEL_REF="${KERNEL_REF:-v6.12}"
JOBS="${JOBS:-$(getconf _NPROCESSORS_ONLN 2>/dev/null || echo 2)}"
CROSS_COMPILE="${CROSS_COMPILE:-arm-linux-gnueabihf-}"

for cmd in git make gcc; do
  command -v "$cmd" >/dev/null || { echo "Missing command: $cmd" >&2; exit 1; }
done
command -v "${CROSS_COMPILE}gcc" >/dev/null || {
  echo "Missing cross compiler: ${CROSS_COMPILE}gcc. Run setup-host-debian.sh." >&2
  exit 1
}

mkdir -p "$BUILD_DIR/work" "$OUT/kernel"
if [[ ! -d "$SRC/.git" ]]; then
  git clone --filter=blob:none https://git.kernel.org/pub/scm/linux/kernel/git/stable/linux.git "$SRC"
fi
git -C "$SRC" fetch --tags --depth=1 origin "$KERNEL_REF"
git -C "$SRC" checkout --detach FETCH_HEAD
KERNEL_COMMIT="$(git -C "$SRC" rev-parse HEAD)"

cd "$SRC"
make ARCH=arm CROSS_COMPILE="$CROSS_COMPILE" mrproper
make ARCH=arm CROSS_COMPILE="$CROSS_COMPILE" omap2plus_defconfig
make ARCH=arm CROSS_COMPILE="$CROSS_COMPILE" -j"$JOBS" zImage modules dtbs

cp arch/arm/boot/zImage "$OUT/kernel/zImage"
cp .config "$OUT/kernel/kernel.config"
find arch/arm/boot/dts -type f \( -name '*n9*.dtb' -o -name '*n9*.dtbo' \) -print > "$OUT/kernel/n9-dtb-candidates.txt"

if [[ -s "$OUT/kernel/n9-dtb-candidates.txt" ]]; then
  while IFS= read -r dtb; do
    rel="${dtb#arch/arm/boot/dts/}"
    mkdir -p "$OUT/kernel/dtb/$(dirname "$rel")"
    cp "$dtb" "$OUT/kernel/dtb/$rel"
  done < "$OUT/kernel/n9-dtb-candidates.txt"
  echo "N9 device-tree candidate(s) built. They still require hardware validation."
else
  echo "WARNING: no N9 DTB found in kernel ref $KERNEL_REF." >&2
  echo "Kernel zImage built, but this is not yet an N9 boot image." >&2
fi

{
  echo "project=DevNode01 Mobile"
  echo "device=Nokia N9 RM-696 Lankku 16GB"
  echo "kernel_ref=$KERNEL_REF"
  echo "kernel_commit=$KERNEL_COMMIT"
  echo "arch=arm"
  echo "cross_compile=$CROSS_COMPILE"
  echo "host=$(uname -a)"
  echo "build_utc=$(date -u +%Y-%m-%dT%H:%M:%SZ)"
  echo "n9_dtb_candidates=$(wc -l < "$OUT/kernel/n9-dtb-candidates.txt")"
  echo "status=host-build-only; not-flashable"
} > "$OUT/manifest.txt"

(
  cd "$OUT"
  find kernel -type f -print0 | sort -z | xargs -0 -r sha256sum > checksums-kernel.sha256
)
echo "Kernel build stage complete. Artefacts: $OUT/kernel"
