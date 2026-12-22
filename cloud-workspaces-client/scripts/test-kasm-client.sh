#!/usr/bin/env bash
set -Eeuo pipefail
PROJECT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
PORTAL_URL="https://devnode01.papadimitriou.pro"
for path in "$PROJECT_DIR/scripts/build-raw-image.sh" "$PROJECT_DIR/desktop/root-init" "$PROJECT_DIR/desktop/session.sh" "$PROJECT_DIR/desktop/launch-kasm-browser.sh"; do
  test -s "$path" || { echo "Missing runtime file: $path" >&2; exit 1; }
  if grep -Eiq 'llama\.cpp|llama-server|\.gguf|OLMo|Llama 3\.2|athena-live|/usr/bin/athena|software-center/server\.py' "$path"; then
    echo "Local AI or Software Center component found in client runtime: $path" >&2
    exit 1
  fi
done
grep -Fq "$PORTAL_URL" "$PROJECT_DIR/gateway/index.html"
grep -Fq "$PORTAL_URL" "$PROJECT_DIR/gateway/gateway.js"
grep -Fq "DEVNODE01_KASM_PORTAL_URL=$PORTAL_URL" "$PROJECT_DIR/desktop/root-init"
grep -Fq 'file:///usr/share/devnode01/gateway/index.html' "$PROJECT_DIR/desktop/launch-kasm-browser.sh"
grep -Fq 'gateway/index.html' "$PROJECT_DIR/scripts/build-raw-image.sh"
grep -Fq 'launch-kasm-browser.sh' "$PROJECT_DIR/scripts/build-raw-image.sh"
grep -Fq 'startlxde' "$PROJECT_DIR/desktop/session.sh"
grep -Fq 'kasm-client-config.txt' "$PROJECT_DIR/scripts/build-raw-image.sh"
echo "Kasm client boundary checks: PASS"
echo "Portal target: $PORTAL_URL"
echo "Local AI/model/API service and Software Center in client runtime: NONE"
