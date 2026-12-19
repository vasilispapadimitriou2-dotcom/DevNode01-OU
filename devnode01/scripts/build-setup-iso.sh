#!/usr/bin/env bash
set -Eeuo pipefail
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
echo "The release target is now a raw UEFI USB image (.img), not an ISO."
exec "${SCRIPT_DIR}/build-raw-image.sh" "$@"
