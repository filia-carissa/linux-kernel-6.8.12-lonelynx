#!/bin/bash
set -e

if [ ! -f "Kbuild" ]; then
    echo "Error: Run this script from the root of the kernel source folder!"
    exit 1
fi

CLANG_DIR="$PWD/neutron-clang"
OUT_DIR="out"
mkdir -p "$OUT_DIR"

echo "========== [0/5] Downloading Neutron Clang =========="
if [ ! -d "$CLANG_DIR" ]; then
    mkdir -p "$CLANG_DIR"
    wget -qO- "https://github.com/Neutron-Toolchains/clang-build-catalogue/releases/download/06092026/neutron-clang-06092026.tar.zst" | tar --zstd -xf - -C "$CLANG_DIR"
fi
export PATH="$CLANG_DIR/bin:$PATH"

echo "========== [1/5] Preparing Config =========="
cp gentoo.config "$OUT_DIR/.config"

echo "========== [2/5] Cleaning Keys, Debug Info & Enabling Thin-LTO =========="
scripts/config --file "$OUT_DIR/.config" --disable CONFIG_DEBUG_INFO
scripts/config --file "$OUT_DIR/.config" --disable CONFIG_DEBUG_INFO_BTF
scripts/config --file "$OUT_DIR/.config" --disable CONFIG_DEBUG_INFO_DWARF_TOOLCHAIN_DEFAULT
scripts/config --file "$OUT_DIR/.config" --set-str CONFIG_SYSTEM_TRUSTED_KEYS ""
scripts/config --file "$OUT_DIR/.config" --set-str CONFIG_SYSTEM_REVOCATION_KEYS ""
scripts/config --file "$OUT_DIR/.config" --disable CONFIG_MODULE_SIG_FORCE
scripts/config --file "$OUT_DIR/.config" --set-str CONFIG_EXTRA_FIRMWARE ""
scripts/config --file "$OUT_DIR/.config" --disable CONFIG_WERROR
scripts/config --file "$OUT_DIR/.config" --disable CONFIG_LTO_NONE
scripts/config --file "$OUT_DIR/.config" --enable CONFIG_LTO_CLANG_THIN

echo "========== [3/5] Validating Config =========="
make O="$OUT_DIR" LLVM=1 olddefconfig

echo "========== [4/5] Starting the Compilation Process (Tarball) =========="
# specifically for i5 2500, if you want to compile it yourself then change "-march=sandybridge" according to the CPU you are using.
make O="$OUT_DIR" \
    LLVM=1 \
    KCFLAGS="-march=sandybridge -mtune=sandybridge" \
    INSTALL_MOD_STRIP=1 \
    -j$(nproc) \
    tarxz-pkg

echo "========== [5/5] Finished! =========="
