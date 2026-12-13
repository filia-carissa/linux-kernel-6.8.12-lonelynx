#!/bin/bash
set -e

# ====================================================
# SCRIPT BUILD KERNEL OUT-OF-TREE FOR GENTOO
# Target: Intel Core i5-2500 (Sandy Bridge)
# ====================================================

if [ ! -f "Kbuild" ]; then
    echo "Error: Run this script from the root of the kernel source folder!"
    exit 1
fi

OUT_DIR="out"
mkdir -p "$OUT_DIR"

echo "========== [1/5] Preparing Config =========="

if [ ! -f "$OUT_DIR/.config" ]; then
    if [ -f "gentoo.config" ]; then
        echo "Using gentoo.config from root..."
        cp gentoo.config "$OUT_DIR/.config"
    else
        echo "Error: File i5_2500.config not found in root folder!"
        exit 1
    fi
fi

echo "========== [2/5] Cleaning Keys & Debug Info =========="

scripts/config --file "$OUT_DIR/.config" --disable CONFIG_DEBUG_INFO
scripts/config --file "$OUT_DIR/.config" --disable CONFIG_DEBUG_INFO_BTF
scripts/config --file "$OUT_DIR/.config" --disable CONFIG_DEBUG_INFO_DWARF_TOOLCHAIN_DEFAULT
scripts/config --file "$OUT_DIR/.config" --set-str CONFIG_SYSTEM_TRUSTED_KEYS ""
scripts/config --file "$OUT_DIR/.config" --set-str CONFIG_SYSTEM_REVOCATION_KEYS ""
scripts/config --file "$OUT_DIR/.config" --disable CONFIG_MODULE_SIG_FORCE
scripts/config --file "$OUT_DIR/.config" --set-str CONFIG_EXTRA_FIRMWARE ""

echo "========== [3/5] Validating Config =========="
make O="$OUT_DIR" olddefconfig

echo "========== [4/5] Starting the Compilation Process (Tarball) =========="
make O="$OUT_DIR" CC="ccache gcc" INSTALL_MOD_STRIP=1 -j4 tarxz-pkg

echo "========== [5/5] Finished! =========="
echo "The build result file (.tar.xz) is available in the folder: $OUT_DIR/"
