#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/.." && pwd)"
source "$ROOT/scripts/env.sh"

fail=0
check_dir() { [ -d "$2" ] && echo "OK   $1: $2" || { echo "FAIL $1: $2" >&2; fail=1; }; }
check_file() { [ -e "$2" ] && echo "OK   $1: $2" || { echo "FAIL $1: $2" >&2; fail=1; }; }
check_cmd() { command -v "$1" >/dev/null 2>&1 && echo "OK   cmd: $(command -v "$1")" || { echo "FAIL cmd: $1 not in PATH" >&2; fail=1; }; }

check_dir kernel "$KERNEL_DIR"
check_dir modules "$MODULES_DIR"
check_dir devicetrees "$DTS_DIR"
check_dir clang "$CLANG_DIR"
check_file clang-bin "$CLANG_DIR/bin/clang"
check_file lld "$CLANG_DIR/bin/ld.lld"
check_file gki-config "$KERNEL_DIR/arch/arm64/configs/gki_defconfig"
check_file trinket-config "$KERNEL_DIR/arch/arm64/configs/vendor/trinket_GKI.config"
check_file ginkgo-config "$KERNEL_DIR/arch/arm64/configs/vendor/ginkgo.config"
check_file trinket-dts "$DTS_DIR/qcom/trinket.dtsi"
check_file ginkgo-dts "$DTS_DIR/qcom/ginkgo.dts"
check_file kernel-makefile "$KERNEL_DIR/Makefile"
check_cmd mkbootimg

for name in display audio bt graphics securemsm wlan; do
	if [ -e "$KERNEL_DIR/techpack/$name" ]; then
		echo "OK   techpack/$name -> $(readlink -f "$KERNEL_DIR/techpack/$name")"
	else
		echo "WARN techpack/$name missing (run scripts/setup-links.sh)"
	fi
done

for d in "$KERNEL_DIR" "$MODULES_DIR" "$DTS_DIR" "$ROOT"; do
	echo "--- $(basename "$d")"
	git -C "$d" branch --show-current 2>/dev/null || true
	git -C "$d" log -1 --format='    %h %s' 2>/dev/null || true
done

echo
echo "Kernel version: $(grep -E '^(VERSION|PATCHLEVEL|SUBLEVEL) =' "$KERNEL_DIR/Makefile" | tr '\n' ' ')"
if [ -x "$CLANG_DIR/bin/clang" ]; then
	echo "Toolchain:      $TOOLCHAIN_NAME ($("$CLANG_DIR/bin/clang" --version | head -n1))"
fi
[ "$fail" -eq 0 ] || exit 1
