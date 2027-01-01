##!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")"

: "${CAPTURE_URL:?Set CAPTURE_URL to the preview URL}" ":${CAPTURE_DIR:?Set CAPTURE_DIR to the capture output directory}"
/usr/bin/time -p mkdir -p "$CAPTURE_DIR"

/usr/bin/time -p env CAPTURE_URL="$CAPTURE_URL" CAPTURE_DIR="$CAPTURE_DIR" CAPTURE_READY_SELECTOR="#title" CAPTURE_STRICT="1" node "${RUNTIME_DIR:?}/scripts/default-capture.mjs"
