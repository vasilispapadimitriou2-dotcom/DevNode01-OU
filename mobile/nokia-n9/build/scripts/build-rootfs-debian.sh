#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
BUILD_DIR="$(cd -- "$SCRIPT_DIR/.." && pwd)"
OUT="$BUILD_DIR/output"
ROOTFS="$OUT/rootfs"
SUITE="${DEBIAN_SUITE:-trixie}"
MIRROR="${DEBIAN_MIRROR:-https://deb.debian.org/debian}"

if [[ $EUID -ne 0 ]]; then
  echo "Run with sudo: sudo $0" >&2
  exit 1
fi
for cmd in debootstrap qemu-arm-static chroot; do
  command -v "$cmd" >/dev/null || { echo "Missing $cmd. Run setup-host-debian.sh." >&2; exit 1; }
done
if [[ -e "$ROOTFS" ]]; then
  echo "Refusing to overwrite existing rootfs: $ROOTFS" >&2
  echo "Move it aside or remove it deliberately before retrying." >&2
  exit 1
fi

mkdir -p "$OUT"
debootstrap --foreign --arch=armhf --variant=minbase "$SUITE" "$ROOTFS" "$MIRROR"
install -D -m 0755 "$(command -v qemu-arm-static)" "$ROOTFS/usr/bin/qemu-arm-static"

# Register ARMHF execution support on the x86_64 build host.
if command -v update-binfmts >/dev/null 2>&1; then
  update-binfmts --enable qemu-arm || true
fi
if [[ ! -r /proc/sys/fs/binfmt_misc/status ]]; then
  echo "binfmt_misc is not mounted; cannot safely run ARMHF second-stage." >&2
  exit 1
fi
if ! grep -q '^enabled' /proc/sys/fs/binfmt_misc/status; then
  echo "binfmt_misc is not enabled on this host." >&2
  exit 1
fi
if [[ ! -e /proc/sys/fs/binfmt_misc/qemu-arm ]]; then
  echo "qemu-arm binfmt handler is not registered. Install/enable binfmt-support." >&2
  exit 1
fi
chroot "$ROOTFS" /debootstrap/debootstrap --second-stage

cat > "$ROOTFS/etc/hostname" <<'EOF'
devnode01-n9
EOF
cat > "$ROOTFS/etc/hosts" <<'EOF'
127.0.0.1 localhost
127.0.1.1 devnode01-n9
::1 localhost ip6-localhost ip6-loopback
EOF
cat > "$ROOTFS/etc/apt/sources.list" <<EOF
deb $MIRROR $SUITE main
deb $MIRROR $SUITE-updates main
deb http://security.debian.org/debian-security $SUITE-security main
EOF

chroot "$ROOTFS" /usr/bin/apt-get update
chroot "$ROOTFS" /usr/bin/apt-get install -y --no-install-recommends \
  apt ca-certificates iproute2 iputils-ping kmod netbase systemd-sysv udev
chroot "$ROOTFS" /usr/bin/apt-get clean
rm -f "$ROOTFS/usr/bin/qemu-arm-static"

{
  echo "rootfs_suite=$SUITE"
  echo "rootfs_arch=armhf"
  echo "rootfs_mirror=$MIRROR"
  echo "rootfs_status=minimal-userspace; no-phone-stack; not-flashable"
} >> "$OUT/manifest.txt"

(
  cd "$OUT"
  tar --numeric-owner --xattrs --acls -czf rootfs-armhf.tar.gz rootfs
  sha256sum rootfs-armhf.tar.gz > checksums-rootfs.sha256
)
echo "Minimal ARMHF rootfs created at $OUT/rootfs"
