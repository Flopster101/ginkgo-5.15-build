#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/.." && pwd)"
source "$ROOT/scripts/env.sh"

if [ ! -x "$CLANG_DIR/bin/clang" ]; then
	echo "error: clang not found at $CLANG_DIR/bin/clang" >&2
	echo "       set CLANG_DIR or TOOLCHAIN_NAME" >&2
	exit 1
fi
if [ ! -x "$CLANG_DIR/bin/ld.lld" ]; then
	echo "error: ld.lld not found at $CLANG_DIR/bin/ld.lld" >&2
	exit 1
fi

export PATH="$CLANG_DIR/bin:$PATH"
export CC=clang
export LD=ld.lld
export AR=llvm-ar
export NM=llvm-nm
export OBJCOPY=llvm-objcopy
export OBJDUMP=llvm-objdump
export STRIP=llvm-strip
export READELF=llvm-readelf
export HOSTCC=clang
export HOSTCXX=clang++
export HOSTLD=ld.lld
export HOSTAR=llvm-ar
export KBUILD_BUILD_USER="${KBUILD_BUILD_USER:-ginkgo}"
export KBUILD_BUILD_HOST="${KBUILD_BUILD_HOST:-ginkgo}"

echo "==> Toolchain: $("$CLANG_DIR/bin/clang" --version | head -n1)"
echo "==> LLD:       $("$CLANG_DIR/bin/ld.lld" --version | head -n1)"
