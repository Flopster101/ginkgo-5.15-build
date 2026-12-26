#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/.." && pwd)"
source "$ROOT/scripts/env.sh"

[ -f "$BOOTIMG" ] || { echo "error: missing $BOOTIMG (run build-kernel.sh first)" >&2; exit 1; }
[ -f "$DTBO_OUT" ] || { echo "error: missing $DTBO_OUT (run build-kernel.sh first)" >&2; exit 1; }

ramdisk_tag="ramdisk"
[ "$PACK_RAMDISK" = 1 ] || ramdisk_tag="ramdiskless"

skip_tag="noskip"
[ "$SKIP_INITRAMFS" = 1 ] && skip_tag="skip"

earlycon_tag="noearlycon"
[ "$UART" = 1 ] && earlycon_tag="earlycon"

class_tag="${ramdisk_tag}-${skip_tag}-${earlycon_tag}"
[ "$PERMISSIVE" = 1 ] && class_tag="${class_tag}-permissive"

TIMESTAMP="${TIMESTAMP:-$(date +%Y%m%d-%H%M%S)}"
ZIP_OUT="${ZIP_OUT:-$OUT_DIR/ginkgo-5.15-${TIMESTAMP}-${class_tag}.zip}"

echo "==> packing $ZIP_OUT"
python3 - "$BOOTIMG" "$DTBO_OUT" "$ZIP_OUT" <<'PY'
import sys, zipfile

boot_img, dtbo_img, zip_out = sys.argv[1], sys.argv[2], sys.argv[3]

update_binary = """#!/sbin/sh
OUTFD="$2"
ZIPFILE="$3"

ui_print() {
	echo "ui_print $1" > "/proc/self/fd/$OUTFD"
	echo "ui_print" > "/proc/self/fd/$OUTFD"
}

abort() {
	ui_print "ERROR: $1"
	exit 1
}

find_part() {
	name="$1"
	for path in \\
		"/dev/block/bootdevice/by-name/$name" \\
		"/dev/block/by-name/$name" \\
		"/dev/block/platform/soc/4744000.sdhci/by-name/$name"; do
		if [ -e "$path" ]; then
			echo "$path"
			return 0
		fi
	done
	return 1
}

BOOT_PART="$(find_part boot)" || abort "boot partition not found"
DTBO_PART="$(find_part dtbo)" || abort "dtbo partition not found"

TMPDIR="/tmp/ginkgo-flash"
rm -rf "$TMPDIR"
mkdir -p "$TMPDIR" || abort "failed to create temp dir"
trap 'rm -rf "$TMPDIR"' EXIT

ui_print "Flashing ginkgo 5.15 kernel..."
unzip -o "$ZIPFILE" boot.img dtbo.img -d "$TMPDIR" >/dev/null || abort "failed to extract images"
[ -s "$TMPDIR/boot.img" ] || abort "boot.img missing or empty"
[ -s "$TMPDIR/dtbo.img" ] || abort "dtbo.img missing or empty"

ui_print "Writing boot.img -> $BOOT_PART"
dd if="$TMPDIR/boot.img" of="$BOOT_PART" bs=4096 || abort "failed to write boot.img"

ui_print "Writing dtbo.img -> $DTBO_PART"
dd if="$TMPDIR/dtbo.img" of="$DTBO_PART" bs=4096 || abort "failed to write dtbo.img"

sync
ui_print "Done."
"""

updater_script = "# updater-script\n"

with zipfile.ZipFile(zip_out, "w", compression=zipfile.ZIP_DEFLATED) as zf:
    zi = zipfile.ZipInfo("META-INF/com/google/android/update-binary")
    zi.create_system = 3
    zi.external_attr = 0o100755 << 16
    zf.writestr(zi, update_binary)

    zi_s = zipfile.ZipInfo("META-INF/com/google/android/updater-script")
    zi_s.create_system = 3
    zi_s.external_attr = 0o100644 << 16
    zf.writestr(zi_s, updater_script)

    zf.write(boot_img, "boot.img")
    zf.write(dtbo_img, "dtbo.img")
PY

ls -lh "$ZIP_OUT"
