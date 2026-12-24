#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/.." && pwd)"
source "$ROOT/scripts/env.sh"

for d in "$KERNEL_DIR" "$MODULES_DIR" "$DTS_DIR"; do
	[ -d "$d" ] || { echo "error: missing $d" >&2; exit 1; }
done

KERNEL_PARENT="$(dirname "$KERNEL_DIR")"

ensure_sibling() {
	local name="$1" target="$2"
	local link="$KERNEL_PARENT/$name"
	local real_target real_link
	real_target="$(readlink -f "$target")"
	real_link="$(readlink -f "$link" 2>/dev/null || true)"
	if [ "$real_link" = "$real_target" ]; then
		echo "sibling $name OK: $real_target"
		return 0
	fi
	if [ -e "$link" ] && [ ! -L "$link" ]; then
		echo "error: $link exists and is not a symlink to $real_target" >&2
		exit 1
	fi
	ln -sfn "$real_target" "$link"
	echo "linked ../$name -> $real_target"
}

ensure_sibling sm6125-modules "$MODULES_DIR"
ensure_sibling sm6125-devicetrees "$DTS_DIR"

for rel in \
	sm6125-modules \
	arch/arm64/boot/dts/vendor/qcom \
	techpack/display \
	techpack/audio \
	techpack/bt \
	techpack/graphics \
	techpack/securemsm \
	techpack/wlan \
	techpack/dataipa/drivers/platform/msm/gsi \
	techpack/dataipa/drivers/platform/msm/ipa \
	drivers/net/ethernet/qualcomm/rmnet_vendor/src; do
	[ -e "$KERNEL_DIR/$rel" ] || {
		echo "error: in-tree symlink does not resolve: $rel" >&2
		exit 1
	}
done
