# ginkgo-5.15-build

Build scripts for the ginkgo / willow 5.15 kernel, `boot.img`, and `dtbo.img`.

## Setup

Run from the kernel root:

    ../ginkgo-5.15-build/setup.sh

This creates a `./build-kernel.sh` symlink in the kernel root pointing to
`scripts/build-kernel.sh`.

The kernel repo uses AOSP inline relative symlinks expecting `../sm6125-modules`
and `../sm6125-devicetrees` next to the kernel tree (matching
`kernel/xiaomi/sm6125{,-devicetrees,-modules}`). Both standalone GitHub repo
names and AOSP inline names are supported automatically:

- `KERNEL_DIR`: `$PWD` when invoked from a kernel tree, otherwise
  `../android_kernel_xiaomi_sm6125-5.15`
- `MODULES_DIR`: `../sm6125-modules` if present, otherwise
  `../android_kernel_xiaomi_sm6125-modules-5.15`
- `DTS_DIR`: `../sm6125-devicetrees` if present, otherwise
  `../android_kernel_xiaomi_sm6125-devicetrees-5.15`
- `CLANG_DIR`: `../toolchains/aospclang-r510928` relative to the kernel root
  (override with `CLANG_DIR`, or `TOOLCHAIN_ROOT` and `TOOLCHAIN_NAME`)

When `MODULES_DIR` or `DTS_DIR` is not already at `../sm6125-{modules,devicetrees}`,
`scripts/setup-links.sh` creates sibling symlinks next to the kernel tree without
modifying any tracked files.

## Build

From the kernel root:

    ./build-kernel.sh
    ./build-kernel.sh --permissive
    ./build-kernel.sh --skip-initramfs
    ./build-kernel.sh --uart
    ./build-kernel.sh --ramdisk /path/to/ramdisk
    ./build-kernel.sh --no-ramdisk
    ./build-kernel.sh --zip
    ./build-kernel.sh --help

`build-kernel.sh` writes `Image.gz`, `dtbo.img`, and `boot.img` under `out/`.
The default cmdline boots with SELinux enforcing; pass `--permissive` to add
`androidboot.selinux=permissive`, `--skip-initramfs` to enable
`CONFIG_INIT_SKIP_INITRAMFS` for legacy system-as-root bootloaders, and
`--uart` to enable earlycon serial logging. A default LineageOS ramdisk is
bundled; override it with `--ramdisk PATH` (or `RAMDISK`), or skip it with
`--no-ramdisk`. Pass `--zip` (or run `scripts/make-zip.sh`) to pack `boot.img`
and `dtbo.img` into a timestamped recovery-flashable zip named by build class.

Environment overrides: `KERNEL_DIR`, `MODULES_DIR`, `DTS_DIR`, `CLANG_DIR`,
`TOOLCHAIN_ROOT`, `TOOLCHAIN_NAME`, `OUT_DIR`, `RAMDISK`, `BOOTIMG`, `JOBS`,
`CMDLINE`.
