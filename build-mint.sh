#!/bin/bash
set -e
if [ ! -f "Kbuild" ]; then
 echo "Error: Run this script from the root of the kernel source folder!"
 exit 1
fi

OUT_DIR="out"
mkdir -p "$OUT_DIR"

echo "========== [1/5] Preparing Config =========="
 cp mint.config "$OUT_DIR/.config"
echo "========== [2/5] Cleaning Canonical Keys & Module Signing =========="

scripts/config --file "$OUT_DIR/.config" --disable CONFIG_DEBUG_INFO
scripts/config --file "$OUT_DIR/.config" --disable CONFIG_DEBUG_INFO_BTF
scripts/config --file "$OUT_DIR/.config" --disable CONFIG_DEBUG_INFO_DWARF_TOOLCHAIN_DEFAULT
scripts/config --file "$OUT_DIR/.config" --set-str CONFIG_SYSTEM_TRUSTED_KEYS ""
scripts/config --file "$OUT_DIR/.config" --set-str CONFIG_SYSTEM_REVOCATION_KEYS ""
scripts/config --file "$OUT_DIR/.config" --disable CONFIG_MODULE_SIG_FORCE
scripts/config --file "$OUT_DIR/.config" --set-str CONFIG_EXTRA_FIRMWARE ""
scripts/config --file "$OUT_DIR/.config" --enable CONFIG_DEBUG_INFO_NONE

echo "========== [3/5] Sync Config with Out-of-Tree =========="
make O="$OUT_DIR" olddefconfig
echo "========== [4/5] Starting the Compilation Process (Out-of-Tree) =========="
make O="$OUT_DIR" KCFLAGS="-std=gnu11" INSTALL_MOD_STRIP=1 -j$(nproc) bindeb-pkg
echo "========== [5/5] Finished! =========="
