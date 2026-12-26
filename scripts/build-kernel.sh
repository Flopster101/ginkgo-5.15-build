#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/.." && pwd)"
source "$ROOT/scripts/env.sh"

usage() {
	cat <<'EOF'
Usage: ./build-kernel.sh [OPTIONS]

Builds the ginkgo 5.15 kernel, dtbo.img, and boot.img.

Options:
  -p, --permissive   Add androidboot.selinux=permissive to the boot cmdline
  --skip-initramfs   Enable CONFIG_INIT_SKIP_INITRAMFS for legacy SAR boot
  --uart             Add earlycon UART logging parameters to the boot cmdline
  -r, --ramdisk PATH Use a custom ramdisk image
  --no-ramdisk       Pack boot.img without a ramdisk
  -z, --zip          Pack a flashable recovery zip with boot.img and dtbo.img
  -h, --help         Show this help and exit

Outputs:
  $OUT_DIR/arch/arm64/boot/Image.gz
  $OUT_DIR/dtbo.img
  $OUT_DIR/boot.img
  $OUT_DIR/ginkgo-5.15-<timestamp>-<class>.zip (with --zip)

Environment:
  KERNEL_DIR      Kernel tree (default: current directory if it is the kernel
                  root, otherwise $WORKSPACE/android_kernel_xiaomi_sm6125-5.15)
  MODULES_DIR     Qualcomm techpack and modules tree
  DTS_DIR         Device tree tree
  TOOLCHAIN_NAME  Toolchain directory name (default: aospclang-r510928)
  TOOLCHAIN_ROOT  Toolchain parent directory (default: ../toolchains from the
                  kernel root)
  CLANG_DIR       Explicit toolchain root (overrides TOOLCHAIN_ROOT/NAME)
  OUT_DIR         Build output directory (default: <build repo>/out)
  RAMDISK         Ramdisk image for boot.img (default: <build repo>/default-ramdisk.cpio.gz)
  PACK_RAMDISK    Set to 0 to pack boot.img without a ramdisk
  BOOTIMG         Output boot image path (default: $OUT_DIR/boot.img)
  CMDLINE         Override the boot cmdline (permissive and uart flags are ignored)
  JOBS            Parallel build jobs (default: nproc)
  BUILD_LOG       Kernel build log (default: <build repo>/logs/build-kernel.log)
  PERMISSIVE      Set to 1 to build with SELinux permissive (same as --permissive)
  SKIP_INITRAMFS  Set to 1 to honor skip_initramfs (same as --skip-initramfs)
  UART            Set to 1 to enable earlycon UART logging (same as --uart)
  MAKE_ZIP        Set to 1 to pack a flashable zip (same as --zip)
  ZIP_OUT         Output flashable zip path (default: $OUT_DIR/ginkgo-5.15-...)

Examples:
  ./build-kernel.sh
  ./build-kernel.sh --permissive
  ./build-kernel.sh --skip-initramfs
  ./build-kernel.sh --uart
  ./build-kernel.sh --ramdisk /path/to/ramdisk
  ./build-kernel.sh --no-ramdisk
  ./build-kernel.sh --zip
EOF
}

while [ $# -gt 0 ]; do
	case "$1" in
		-h|--help)
			usage
			exit 0
			;;
		-p|--permissive)
			PERMISSIVE=1
			;;
		--skip-initramfs)
			SKIP_INITRAMFS=1
			;;
		--uart)
			UART=1
			;;
		-r|--ramdisk)
			shift
			[ $# -gt 0 ] || { echo "error: --ramdisk requires a path" >&2; exit 1; }
			RAMDISK="$1"
			PACK_RAMDISK=1
			;;
		--no-ramdisk)
			PACK_RAMDISK=0
			;;
		-z|--zip)
			MAKE_ZIP=1
			;;
		*)
			echo "error: unknown argument: $1" >&2
			usage >&2
			exit 1
			;;
	esac
	shift
done
export PERMISSIVE SKIP_INITRAMFS UART MAKE_ZIP PACK_RAMDISK RAMDISK

source "$ROOT/scripts/toolchain.sh"

mkdir -p "$OUT_DIR"

echo "==> setup techpack symlinks"
bash "$ROOT/scripts/setup-links.sh"

echo "==> gki_defconfig"
make -C "$KERNEL_DIR" O="$OUT_DIR" ARCH=arm64 gki_defconfig

echo "==> merge trinket + ginkgo fragments"
"$KERNEL_DIR/scripts/kconfig/merge_config.sh" -m -O "$OUT_DIR" \
	"$OUT_DIR/.config" \
	"$KERNEL_DIR/arch/arm64/configs/vendor/trinket_GKI.config" \
	"$KERNEL_DIR/arch/arm64/configs/vendor/ginkgo.config"

"$KERNEL_DIR/scripts/config" --file "$OUT_DIR/.config" --disable WERROR
"$KERNEL_DIR/scripts/config" --file "$OUT_DIR/.config" --set-str LOCALVERSION "-ginkgo"
if [ "${SKIP_INITRAMFS:-0}" = "1" ]; then
	"$KERNEL_DIR/scripts/config" --file "$OUT_DIR/.config" --enable INIT_SKIP_INITRAMFS
fi

echo "==> olddefconfig"
make -C "$KERNEL_DIR" O="$OUT_DIR" ARCH=arm64 olddefconfig

if grep -qE '^CONFIG_LTO_CLANG_(FULL|THIN)=y' "$OUT_DIR/.config"; then
	echo "error: LTO enabled; use CONFIG_LTO_NONE" >&2
	exit 1
fi

if grep -q '^CONFIG_.*=m$' "$OUT_DIR/.config"; then
	echo "error: modules remain in the final config; monolithic build needs =y everywhere" >&2
	grep '^CONFIG_.*=m$' "$OUT_DIR/.config" | head >&2
	exit 1
fi

CC_CMD=clang
if command -v ccache >/dev/null 2>&1; then
	CC_CMD="ccache clang"
fi

BUILD_LOG="${BUILD_LOG:-$ROOT/logs/build-kernel.log}"
mkdir -p "$(dirname "$BUILD_LOG")"

echo "==> build Image.gz + ${DTB_TARGET} (log: $BUILD_LOG)"
set +e
make -C "$KERNEL_DIR" O="$OUT_DIR" ARCH=arm64 -j"$JOBS" \
	LLVM=1 LLVM_IAS=1 \
	CC="$CC_CMD" HOSTCC="$CC_CMD" CLANG_TRIPLE="$CLANG_TRIPLE" \
	CROSS_COMPILE="$CROSS_COMPILE" \
	Image.gz "$DTB_TARGET" 2>&1 | tee "$BUILD_LOG"
status=${PIPESTATUS[0]}
set -e

if [ "$status" -ne 0 ]; then
	echo "error: build failed (make exit $status); see $BUILD_LOG" >&2
	exit 1
fi

ls -lh "$OUT_DIR/arch/arm64/boot/Image.gz"

echo "==> build dtbo.img"
bash "$ROOT/scripts/make-dtbo.sh"

echo "==> build boot.img"
bash "$ROOT/scripts/build-bootimg.sh"

if [ "${MAKE_ZIP:-0}" = "1" ]; then
	echo "==> build flashable zip"
	bash "$ROOT/scripts/make-zip.sh"
fi
