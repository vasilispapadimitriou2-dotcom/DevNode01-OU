#!/usr/bin/env bash
set -Eeuo pipefail

if [[ "$(uname -m)" != "x86_64" ]]; then
  echo "This host setup is intended for an x86_64 Arch Linux PC." >&2
  exit 1
fi

if ! command -v pacman >/dev/null 2>&1; then
  echo "pacman was not found. Use an Arch Linux or Arch-based build host." >&2
  exit 1
fi

if ! command -v sudo >/dev/null 2>&1; then
  echo "sudo is required to install the host packages." >&2
  exit 1
fi

echo "Installing pmbootstrap and AArch64 QEMU components..."
sudo pacman -S --needed pmbootstrap git python openssl qemu-system-aarch64 qemu-ui-gtk qemu-img

echo
echo "Host dependencies installed."
echo "Next: bash mobile/pinephone/build/build-pinephone.sh"
