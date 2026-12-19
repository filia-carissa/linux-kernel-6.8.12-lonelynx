#!/bin/bash
set -e
if [ ! -f "Kbuild" ]; then
 echo "Error: Run this script from the root of the kernel source folder!"
 exit 1
fi

OUT_DIR="out"
INSTALL_DIR="pkg"
mkdir -p "$OUT_DIR" "$INSTALL_DIR"

echo "========== [1/5] Preparing Config =========="
# GANTI mint.config -> arch.config
 cp arch.config "$OUT_DIR/.config"

echo "========== [2/5] Cleaning Keys & Module Signing =========="
scripts/config --file "$OUT_DIR/.config" --disable CONFIG_DEBUG_INFO
scripts/config --file "$OUT_DIR/.config" --disable CONFIG_DEBUG_INFO_BTF
scripts/config --file "$OUT_DIR/.config" --disable CONFIG_DEBUG_INFO_DWARF_TOOLCHAIN_DEFAULT
scripts/config --file "$OUT_DIR/.config" --set-str CONFIG_SYSTEM_TRUSTED_KEYS ""
scripts/config --file "$OUT_DIR/.config" --set-str CONFIG_SYSTEM_REVOCATION_KEYS ""
scripts/config --file "$OUT_DIR/.config" --disable CONFIG_MODULE_SIG_FORCE
scripts/config --file "$OUT_DIR/.config" --set-str CONFIG_EXTRA_FIRMWARE ""
scripts/config --file "$OUT_DIR/.config" --enable CONFIG_DEBUG_INFO_NONE
scripts/config --file "$OUT_DIR/.config" --disable CONFIG_DRM_XE
scripts/config --file "$OUT_DIR/.config" --enable CONFIG_DRM_I915
scripts/config --file "$OUT_DIR/.config" --disable CONFIG_MODULE_SIG
scripts/config --file "$OUT_DIR/.config" --disable CONFIG_MODULE_SIG_ALL
scripts/config --file "$OUT_DIR/.config" --disable CONFIG_MODULE_SIG_FORCE
scripts/config --file "$OUT_DIR/.config" --disable CONFIG_MODULE_SIG_SHA512
scripts/config --file "$OUT_DIR/.config" --disable CONFIG_MODULE_SIG_SHA256
scripts/config --file "$OUT_DIR/.config" --enable CONFIG_DEBUG_INFO_NONE

echo "========== [3/5] Sync Config =========="
make O="$OUT_DIR" olddefconfig

echo "========== [4/5] Starting Compilation =========="
make O="$OUT_DIR" KCFLAGS="-std=gnu11" INSTALL_MOD_STRIP=1 -j$(nproc) all

echo "========== [4.5/5] Install ke Staging Folder =========="
make O="$OUT_DIR" INSTALL_MOD_PATH="$PWD/$INSTALL_DIR" modules_install
cp "$OUT_DIR/arch/x86/boot/bzImage" "$INSTALL_DIR/vmlinuz-linux-cachyos-6.8"
cp "$OUT_DIR/System.map" "$INSTALL_DIR/System.map"
cp "$OUT_DIR/.config" "$INSTALL_DIR/config"

echo "========== [5/5] Finished! =========="
ls -lh "$INSTALL_DIR/"
