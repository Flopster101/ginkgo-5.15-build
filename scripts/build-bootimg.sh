#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/.." && pwd)"
source "$ROOT/scripts/env.sh"

[ -f "$KERNEL_IMAGE" ] || { echo "missing $KERNEL_IMAGE; run build-kernel.sh" >&2; exit 1; }
[ -f "$DTB" ] || { echo "missing $DTB; set DTB=..." >&2; exit 1; }
RAMDISK_ARGS=()
if [ "$PACK_RAMDISK" = 1 ]; then
	[ -f "$RAMDISK" ] || { echo "missing $RAMDISK; set RAMDISK=<ramdisk image>" >&2; exit 1; }
	RAMDISK_ARGS=(--ramdisk "$RAMDISK")
fi

BASE_CMDLINE="console=ttyMSM0,115200n8 androidboot.console=ttyMSM0 androidboot.hardware=qcom androidboot.boot_devices=soc/4744000.sdhci androidboot.configfs=true androidboot.usbcontroller=4e00000.dwc3 loop.max_part=7"
if [ -z "${CMDLINE:-}" ]; then
	CMDLINE="$BASE_CMDLINE"
	if [ "$PERMISSIVE" = 1 ]; then
		CMDLINE="$CMDLINE androidboot.selinux=permissive"
	fi
	if [ "$UART" = 1 ]; then
		CMDLINE="$CMDLINE earlycon=qcom_geni,0x4a90000 keep_bootcon ignore_loglevel loglevel=8 clk_ignore_unused"
	fi
fi
[ "${#CMDLINE}" -lt 512 ] || { echo "cmdline is ${#CMDLINE} bytes; mkbootimg truncates at 512" >&2; exit 1; }

echo "==> packing $BOOTIMG"
mkbootimg \
	--header_version 2 \
	--kernel "$KERNEL_IMAGE" \
	--dtb "$DTB" \
	"${RAMDISK_ARGS[@]}" \
	--cmdline "$CMDLINE" \
	--pagesize "$PAGESIZE" \
	--base "$BASE" \
	--kernel_offset "$KERNEL_OFFSET" \
	--ramdisk_offset "$RAMDISK_OFFSET" \
	--second_offset "$SECOND_OFFSET" \
	--tags_offset "$TAGS_OFFSET" \
	--dtb_offset "$DTB_OFFSET" \
	--os_version "$OS_VERSION" \
	--os_patch_level "$OS_PATCH_LEVEL" \
	-o "$BOOTIMG"

ls -lh "$BOOTIMG"
