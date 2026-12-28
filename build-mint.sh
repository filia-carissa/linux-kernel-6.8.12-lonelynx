#!/bin/bash
set -e

if [ ! -f "Kbuild" ]; then
  echo "Error: Run this script from the root of the kernel source folder!"
  exit 1
fi

OUT_DIR="out"
mkdir -p "$OUT_DIR"

clang --version
ld.lld --version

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
scripts/config --file "$OUT_DIR/.config" --disable CONFIG_LTO_NONE
scripts/config --file "$OUT_DIR/.config" --enable CONFIG_LTO_CLANG
scripts/config --file "$OUT_DIR/.config" --enable CONFIG_LTO_CLANG_THIN
scripts/config --file "$OUT_DIR/.config" --disable CONFIG_GENERIC_CPU
scripts/config --file "$OUT_DIR/.config" --enable CONFIG_MCORE2
scripts/config --file "$OUT_DIR/.config" --disable CONFIG_WERROR
scripts/config --file "$OUT_DIR/.config" --disable CONFIG_CIFS


echo "========== [3/5] Sync Config with Out-of-Tree =========="
make O="$OUT_DIR" ARCH=x86_64 LLVM=1 LLVM_IAS=1 olddefconfig

echo "========== [4/5] Starting the Compilation Process (Out-of-Tree) =========="
echo "========== [4/5] Starting the Compilation Process (Out-of-Tree) =========="
make O="$OUT_DIR" ARCH=x86_64 LLVM=1 LLVM_IAS=1 \
  KCFLAGS="-march=sandybridge -mtune=sandybridge -fno-builtin-wcslen" \
  LDFLAGS_vmlinux="--no-relax" \
  INSTALL_MOD_STRIP=1 -j$(nproc) bindeb-pkg

echo "========== [5/5] Finished! =========="
