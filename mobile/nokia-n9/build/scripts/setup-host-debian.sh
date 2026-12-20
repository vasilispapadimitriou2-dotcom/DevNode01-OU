#!/usr/bin/env bash
set -euo pipefail

if [[ "$(uname -m)" != "x86_64" ]]; then
  echo "This setup currently targets an x86_64 Debian/Ubuntu host." >&2
  exit 1
fi
if [[ ! -r /etc/os-release ]]; then
  echo "Cannot identify host distribution." >&2
  exit 1
fi
. /etc/os-release
case "${ID:-}" in
  debian|ubuntu) ;;
  *) echo "Use Debian or Ubuntu, or run this in a compatible VM/container." >&2; exit 1 ;;
esac
if [[ $EUID -ne 0 ]]; then
  echo "Run with sudo: sudo $0" >&2
  exit 1
fi

export DEBIAN_FRONTEND=noninteractive
apt-get update
apt-get install -y --no-install-recommends \
  bc bison build-essential ca-certificates cpio curl debootstrap \
  device-tree-compiler file flex gcc-arm-linux-gnueabihf \
  git kmod libncurses-dev make python3 python3-pip \
  binfmt-support qemu-user-static rsync xz-utils

echo
echo "Host dependencies installed."
echo "Next: run ./scripts/build-kernel.sh as your normal user."
echo "Rootfs creation requires sudo ./scripts/build-rootfs-debian.sh."
