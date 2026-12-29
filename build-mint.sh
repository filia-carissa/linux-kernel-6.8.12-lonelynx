#!/bin/bash
set -e

if [ ! -f "Kbuild" ]; then
  echo "Error: Run this script from the root of the kernel source folder!"
  exit 1
fi

OUT_DIR="out"
mkdir -p "$OUT_DIR"

TOOLCHAIN_BIN="$HOME/toolchains/neutron-clang/bin"
if [ -d "$TOOLCHAIN_BIN" ]; then
  export PATH="$TOOLCHAIN_BIN:$PATH"
else
  echo "Warning: Neutron Clang not found at $TOOLCHAIN_BIN, falling back to system PATH"
fi

if command -v ccache &> /dev/null; then
  echo "ccache detected: wrapping clang with ccache"
  CC_CMD="ccache clang"
else
  CC_CMD="clang"
fi

clang --version
ld.lld --version

echo "========== [1/5] Preparing Config & Patching LLD Compatibility =========="
cp mint.config "$OUT_DIR/.config"

if ! grep -q -- "--no-relax" arch/x86/boot/compressed/Makefile; then
  sed -i 's/^LDFLAGS_vmlinux :=/LDFLAGS_vmlinux := --no-relax -z notext --undefined-version --orphan-handling=warn /g' arch/x86/boot/compressed/Makefile
fi

if ! grep -q -- "--undefined-version" Makefile; then
  sed -i 's/^LDFLAGS_vmlinux[[:space:]]*=/LDFLAGS_vmlinux = --undefined-version --orphan-handling=warn /g' Makefile
fi

echo "========== [2/5] Configuring LTO, Strip Debug & CPU Optimizations =========="
scripts/config --file "$OUT_DIR/.config" --disable CONFIG_DEBUG_INFO
scripts/config --file "$OUT_DIR/.config" --disable CONFIG_DEBUG_INFO_BTF
scripts/config --file "$OUT_DIR/.config" --disable CONFIG_DEBUG_INFO_DWARF_TOOLCHAIN_DEFAULT
scripts/config --file "$OUT_DIR/.config" --disable CONFIG_DEBUG_INFO_DWARF4
scripts/config --file "$OUT_DIR/.config" --disable CONFIG_DEBUG_INFO_DWARF5
scripts/config --file "$OUT_DIR/.config" --disable CONFIG_DEBUG_INFO_SPLIT
scripts/config --file "$OUT_DIR/.config" --disable CONFIG_GDB_SCRIPTS
scripts/config --file "$OUT_DIR/.config" --enable CONFIG_DEBUG_INFO_NONE

scripts/config --file "$OUT_DIR/.config" --set-str CONFIG_SYSTEM_TRUSTED_KEYS ""
scripts/config --file "$OUT_DIR/.config" --set-str CONFIG_SYSTEM_REVOCATION_KEYS ""
scripts/config --file "$OUT_DIR/.config" --disable CONFIG_MODULE_SIG
scripts/config --file "$OUT_DIR/.config" --disable CONFIG_MODULE_SIG_ALL
scripts/config --file "$OUT_DIR/.config" --disable CONFIG_MODULE_SIG_FORCE
scripts/config --file "$OUT_DIR/.config" --set-str CONFIG_EXTRA_FIRMWARE ""

scripts/config --file "$OUT_DIR/.config" --disable CONFIG_LTO_NONE
scripts/config --file "$OUT_DIR/.config" --enable CONFIG_LTO_CLANG
scripts/config --file "$OUT_DIR/.config" --disable CONFIG_LTO_CLANG_THIN
scripts/config --file "$OUT_DIR/.config" --enable CONFIG_LTO_CLANG_FULL

scripts/config --file "$OUT_DIR/.config" --enable CONFIG_GENERIC_CPU
scripts/config --file "$OUT_DIR/.config" --disable CONFIG_MCORE2

scripts/config --file "$OUT_DIR/.config" --disable CONFIG_WERROR
scripts/config --file "$OUT_DIR/.config" --set-val CONFIG_FRAME_WARN 2048

echo "========== [3/5] Sync Config with Out-of-Tree =========="
make O="$OUT_DIR" ARCH=x86_64 LLVM=1 LLVM_IAS=1 olddefconfig

MY_KCFLAGS="-march=sandybridge -mtune=sandybridge -fno-builtin-wcslen -fno-builtin-bcmp -fno-builtin-stpcpy -mllvm -enable-machine-outliner=never"

echo "========== [4/5] Fast-Fail Check: Building bzImage First =========="
make O="$OUT_DIR" ARCH=x86_64 LLVM=1 LLVM_IAS=1 \
  CC="$CC_CMD" \
  KCFLAGS="$MY_KCFLAGS" \
  -j$(nproc) bzImage

echo "========== [5/5] Building Modules & Packaging .deb =========="
make O="$OUT_DIR" ARCH=x86_64 LLVM=1 LLVM_IAS=1 \
  CC="$CC_CMD" \
  KCFLAGS="$MY_KCFLAGS" \
  INSTALL_MOD_STRIP="--strip-debug" \
  -j$(nproc) bindeb-pkg

echo "========== Finished! =========="
