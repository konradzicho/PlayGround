#!/usr/bin/env bash
set -euo pipefail
PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$PROJECT_DIR"

: "${CAPTURE_URL:?CAPTURE_URL is required}"
: "${CAPTURE_DIR:?CAPTURE_DIR is required}"

cleanup() {
  /usr/bin/time -p playwright-cli close >/dev/null 2>&1 || true
}
trap cleanup EXIT

/usr/bin/time -p mkdir -p "$CAPTURE_DIR"

SESSION="capture-$$"
export PLAYWRIGHT_CLI_SESSION="$SESSION"

set +e
/usr/bin/time -p playwright-cli open "$CAPTURE_URL" >/dev/null 2>&1
OPEN_STATUS=$?
set -e
if [[ $OPEN_STATUS -ne 0 ]]; then
  echo "Browser navigation failure while opening $CAPTURE_URL (temporary infrastructure error)." >&2
  exit 75
fi

# Wait for the app's rendered game surface, rather than for navigation alone.
/usr/bin/time -p sleep 2
if ! /usr/bin/time -p playwright-cli snapshot >/dev/null 2>&1; then
  echo "Browser snapshot failure: rendered content could not be queried." >&2
  exit 1
fi

/usr/bin/time -p playwright-cli screenshot --filename "$CAPTURE_DIR/final-desktop.png" >/dev/null 2>&1
DESKTOP_STATUS=$?
if [[ $DESKTOP_STATUS -ne 0 ]]; then
  echo "Desktop screenshot capture failed." >&2
  exit 1
fi

/usr/bin/time -p playwright-cli resize 390 844 >/dev/null 2>&1
/usr/bin/time -p sleep 1
/usr/bin/time -p playwright-cli screenshot --filename "$CAPTURE_DIR/final-mobile.png" >/dev/null 2>&1
MOBILE_STATUS=$?
if [[ $MOBILE_STATUS -ne 0 ]]; then
  echo "Mobile screenshot capture failed." >&2
  exit 1
fi

cleanup
trap - EXIT

if [[ ! -s "$CAPTURE_DIR/final-desktop.png" || ! -s "$CAPTURE_DIR/final-mobile.png" ]]; then
  echo "Rendering defect: one or both final screenshots are missing or empty." >&2
  exit 1
fi

printf 'Captured desktop and mobile screenshots in %s\n' "$CAPTURE_DIR"
