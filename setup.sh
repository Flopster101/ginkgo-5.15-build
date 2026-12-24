#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"

if [ ! -f Makefile ] || [ ! -d arch/arm64 ]; then
	echo "error: run this from the kernel root" >&2
	exit 1
fi

if [ -e build-kernel.sh ] && [ ! -L build-kernel.sh ]; then
	echo "error: ./build-kernel.sh already exists and is not a symlink" >&2
	exit 1
fi

ln -sfn "$REPO_ROOT/scripts/build-kernel.sh" build-kernel.sh
chmod +x "$REPO_ROOT/scripts/build-kernel.sh"

if [ -d .git ]; then
	mkdir -p .git/info
	grep -qxF '/build-kernel.sh' .git/info/exclude 2>/dev/null ||
		echo '/build-kernel.sh' >> .git/info/exclude
fi

echo "created ./build-kernel.sh -> $REPO_ROOT/scripts/build-kernel.sh"
