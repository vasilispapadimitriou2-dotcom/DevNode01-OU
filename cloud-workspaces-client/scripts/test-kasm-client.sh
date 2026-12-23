#!/usr/bin/env bash
set -Eeuo pipefail
PROJECT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
DEVNODE01_PORTAL_URL="https://devnode01.papadimitriou.pro"
WORKSPACES_PORTAL_URL="https://workspaces.devnode01.eu"
for path in "$PROJECT_DIR/scripts/build-raw-image.sh" "$PROJECT_DIR/desktop/root-init" "$PROJECT_DIR/desktop/session.sh" "$PROJECT_DIR/desktop/launch-kasm-browser.sh"; do
  test -s "$path" || { echo "Missing runtime file: $path" >&2; exit 1; }
  if grep -Eiq 'llama\.cpp|llama-server|\.gguf|OLMo|Llama 3\.2|athena-live|/usr/bin/athena|software-center/server\.py' "$path"; then
    echo "Local AI or Software Center component found in client runtime: $path" >&2
    exit 1
  fi
done
for portal in "$DEVNODE01_PORTAL_URL" "$WORKSPACES_PORTAL_URL"; do
  grep -Fq "$portal" "$PROJECT_DIR/gateway/index.html"
  grep -Fq "$portal" "$PROJECT_DIR/desktop/root-init"
  grep -Fq "$portal" "$PROJECT_DIR/desktop/launch-kasm-browser.sh"
  grep -Fq "$portal" "$PROJECT_DIR/scripts/build-raw-image.sh"
done
grep -Fq 'file:///usr/share/devnode01/gateway/index.html' "$PROJECT_DIR/desktop/launch-kasm-browser.sh"
grep -Fq 'gateway/index.html' "$PROJECT_DIR/scripts/build-raw-image.sh"
grep -Fq 'launch-kasm-browser.sh' "$PROJECT_DIR/scripts/build-raw-image.sh"
grep -Fq 'startlxde' "$PROJECT_DIR/desktop/session.sh"
grep -Fq 'kasm-client-config.txt' "$PROJECT_DIR/scripts/build-raw-image.sh"
echo "Kasm client boundary checks: PASS"
echo "Entry point 1: $DEVNODE01_PORTAL_URL"
echo "Entry point 2: $WORKSPACES_PORTAL_URL"
echo "Local AI/model/API service and Software Center in client runtime: NONE"
