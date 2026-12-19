#!/usr/bin/env bash
set -Eeuo pipefail
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
echo "The release validation target is now the raw UEFI USB image (.img)."
exec "${SCRIPT_DIR}/smoke-test-raw-image.sh" "$@"
