#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/.." && pwd)"
WORKSPACE="${WORKSPACE:-$(cd "$ROOT/.." && pwd)}"

if [ -z "${KERNEL_DIR:-}" ]; then
	if [ -f "$PWD/Makefile" ] && [ -d "$PWD/arch/arm64" ]; then
		KERNEL_DIR="$PWD"
	else
		KERNEL_DIR="$WORKSPACE/android_kernel_xiaomi_sm6125-5.15"
	fi
fi
KERNEL_DIR="$(readlink -f "$KERNEL_DIR")"
KERNEL_PARENT="$(dirname "$KERNEL_DIR")"
if [ -z "${MODULES_DIR:-}" ]; then
	if [ -d "$KERNEL_PARENT/sm6125-modules" ] && [ ! -L "$KERNEL_PARENT/sm6125-modules" ]; then
		MODULES_DIR="$KERNEL_PARENT/sm6125-modules"
	else
		MODULES_DIR="$WORKSPACE/android_kernel_xiaomi_sm6125-modules-5.15"
	fi
fi
if [ -z "${DTS_DIR:-}" ]; then
	if [ -d "$KERNEL_PARENT/sm6125-devicetrees" ] && [ ! -L "$KERNEL_PARENT/sm6125-devicetrees" ]; then
		DTS_DIR="$KERNEL_PARENT/sm6125-devicetrees"
	else
		DTS_DIR="$WORKSPACE/android_kernel_xiaomi_sm6125-devicetrees-5.15"
	fi
fi

OUT_DIR="${OUT_DIR:-$ROOT/out}"
TOOLCHAIN_ROOT="${TOOLCHAIN_ROOT:-$(cd "$(dirname "$KERNEL_DIR")" && pwd)/toolchains}"
TOOLCHAIN_NAME="${TOOLCHAIN_NAME:-aospclang-r510928}"
CLANG_DIR="${CLANG_DIR:-$TOOLCHAIN_ROOT/$TOOLCHAIN_NAME}"

export ARCH=arm64
export CROSS_COMPILE="${CROSS_COMPILE:-aarch64-linux-gnu-}"
export CLANG_TRIPLE="${CLANG_TRIPLE:-aarch64-linux-gnu-}"
export LLVM=1
export LLVM_IAS=1

JOBS="${JOBS:-$(nproc)}"
DTB_TARGET="${DTB_TARGET:-dtbs}"
KERNEL_IMAGE="${KERNEL_IMAGE:-$OUT_DIR/arch/arm64/boot/Image.gz}"
DTB="${DTB:-$OUT_DIR/arch/arm64/boot/dts/vendor/qcom/ginkgo.dtb}"
RAMDISK="${RAMDISK:-$ROOT/default-ramdisk.cpio.gz}"
PACK_RAMDISK="${PACK_RAMDISK:-1}"
BOOTIMG="${BOOTIMG:-$OUT_DIR/boot.img}"
DTBO_OUT="${DTBO_OUT:-$OUT_DIR/dtbo.img}"
PERMISSIVE="${PERMISSIVE:-0}"
SKIP_INITRAMFS="${SKIP_INITRAMFS:-0}"
UART="${UART:-0}"
MAKE_ZIP="${MAKE_ZIP:-0}"

PAGESIZE="${PAGESIZE:-4096}"
BASE="${BASE:-0}"
KERNEL_OFFSET="${KERNEL_OFFSET:-0x00008000}"
RAMDISK_OFFSET="${RAMDISK_OFFSET:-0x01000000}"
SECOND_OFFSET="${SECOND_OFFSET:-0x00f00000}"
TAGS_OFFSET="${TAGS_OFFSET:-0x00000100}"
DTB_OFFSET="${DTB_OFFSET:-0x01f00000}"
OS_VERSION="${OS_VERSION:-10.0.0}"
OS_PATCH_LEVEL="${OS_PATCH_LEVEL:-2022-01}"
