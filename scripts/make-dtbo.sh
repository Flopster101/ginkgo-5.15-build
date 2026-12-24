#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/.." && pwd)"
source "$ROOT/scripts/env.sh"

DTBO_IN="${DTBO_IN:-$OUT_DIR/arch/arm64/boot/dts/vendor/qcom/ginkgo-overlay.dtbo}"
DTBO_OUT="${DTBO_OUT:-$OUT_DIR/dtbo.img}"

[ -f "$DTBO_IN" ] || {
	echo "error: missing $DTBO_IN (run build-kernel.sh first)" >&2
	exit 1
}

python3 - "$DTBO_IN" "$DTBO_OUT" <<'PY'
import struct, sys

dtbo_in, dtbo_out = sys.argv[1], sys.argv[2]
with open(dtbo_in, "rb") as f:
    blob = f.read()

PAGE_SIZE = 4096
HDR_SIZE = 32
ENTRY_SIZE = 32
ENTRY_COUNT = 1
ENTRIES_OFF = HDR_SIZE
DATA_OFF = HDR_SIZE + ENTRY_SIZE * ENTRY_COUNT
TOTAL_SIZE = DATA_OFF + len(blob)

hdr = struct.pack(">8I", 0xd7b7ab1e, TOTAL_SIZE, HDR_SIZE, ENTRY_SIZE,
                  ENTRY_COUNT, ENTRIES_OFF, PAGE_SIZE, 0)
entry = struct.pack(">8I", len(blob), DATA_OFF, 0, 0, 0, 0, 0, 0)

with open(dtbo_out, "wb") as f:
    f.write(hdr)
    f.write(entry)
    f.write(blob)
PY

ls -lh "$DTBO_OUT"
