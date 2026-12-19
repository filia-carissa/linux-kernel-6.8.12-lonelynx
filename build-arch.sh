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
 cp arch.config "$OUT_DIR/.config"

echo "========== [2/5] Cleaning Keys & Module Signing =========="
scripts/config --file "$OUT_DIR/.config" \
  -d DEBUG_INFO \
  -d DEBUG_INFO_BTF \
  -d DEBUG_INFO_DWARF_TOOLCHAIN_DEFAULT \
  -d DEBUG_INFO_DWARF5 \
  -d GDB_SCRIPTS \
  -e DEBUG_INFO_NONE \
  -d MODULE_SIG \
  -d MODULE_SIG_ALL \
  -d MODULE_SIG_FORCE \
  -d MODULE_SIG_SHA512 \
  -d MODULE_SIG_SHA256 \
  -d DRM_XE \
  -e DRM_I915 \
  --set-str SYSTEM_TRUSTED_KEYS "" \
  --set-str SYSTEM_REVOCATION_KEYS "" \
  --set-str EXTRA_FIRMWARE ""

echo "========== [3/5] Sync Config =========="
make O="$OUT_DIR" olddefconfig

echo "========== [4/5] Starting Compilation =========="
make O="$OUT_DIR" KCFLAGS="-std=gnu11" INSTALL_MOD_STRIP=1 -j$(nproc) all

echo "========== [4.5/5] Install ke Staging Folder =========="
make O="$OUT_DIR" INSTALL_MOD_PATH="$PWD/$INSTALL_DIR" INSTALL_MOD_STRIP=1 modules_install
cp "$OUT_DIR/arch/x86/boot/bzImage" "$INSTALL_DIR/vmlinuz-linux-cachyos-6.8"
cp "$OUT_DIR/System.map" "$INSTALL_DIR/System.map"
cp "$OUT_DIR/.config" "$INSTALL_DIR/config"

find "$INSTALL_DIR/lib/modules" -maxdepth 2 -type l \( -name build -o -name source \) -delete

echo "========== [5/5] Finished! =========="
du -sh "$INSTALL_DIR" "$INSTALL_DIR/lib/modules/"* 2>/dev/null || true
ls -lh "$INSTALL_DIR/"
