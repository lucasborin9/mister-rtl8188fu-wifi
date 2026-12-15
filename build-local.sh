#!/bin/bash
# Cross-compile kelebek333/rtl8188fu (rtl8188fu.ko) for the MiSTer FPGA kernel inside WSL.
# Usage (from WSL):   ./build-local.sh [kernel_branch] [driver_ref] [localversion, default -MiSTer]
# Work happens in ~/mister-wifi-build (Linux filesystem); results are copied to
# ./sdcard/linux/wifi-driver next to this script.
set -euo pipefail

KERNEL_BRANCH="${1:-MiSTer-v6.18}"
DRIVER_REF="${2:-master}"
LOCALVER="${3--MiSTer}"   # 3rd arg overrides; pass "" for none
WORK="$HOME/mister-wifi-build"
OUT="$(cd "$(dirname "$0")" && pwd)/sdcard/linux/wifi-driver"
# Same toolchain the MiSTer kernel defconfig was generated with (CONFIG_CC_VERSION_TEXT)
TOOLCHAIN_URL=https://developer.arm.com/-/media/Files/downloads/gnu-a/10.2-2020.11/binrel/gcc-arm-10.2-2020.11-x86_64-arm-none-linux-gnueabihf.tar.xz
export ARCH=arm CROSS_COMPILE=arm-none-linux-gnueabihf-
export PATH="$WORK/toolchain/bin:$PATH"
JOBS="$(nproc)"

for c in gcc make git bc bison flex curl xz modinfo; do
  command -v "$c" >/dev/null || { echo "Missing '$c'. Run:
  sudo apt update && sudo apt install -y build-essential git bc bison flex libssl-dev libelf-dev libncurses-dev curl xz-utils kmod file"; exit 1; }
done

mkdir -p "$WORK" && cd "$WORK"

if [ ! -x toolchain/bin/${CROSS_COMPILE}gcc ]; then
  echo "== Downloading Arm GNU toolchain 10.2-2020.11"
  mkdir -p toolchain
  curl -fL "$TOOLCHAIN_URL" | tar -xJ -C toolchain --strip-components=1
fi
${CROSS_COMPILE}gcc --version | head -1

echo "== Kernel source ($KERNEL_BRANCH)"
if [ -d linux-mister/.git ]; then
  git -C linux-mister fetch --depth 1 origin "$KERNEL_BRANCH"
  git -C linux-mister checkout -q -B "$KERNEL_BRANCH" FETCH_HEAD
else
  git clone --depth 1 --branch "$KERNEL_BRANCH" \
    https://github.com/MiSTer-devel/Linux-Kernel_MiSTer.git linux-mister
fi

echo "== Preparing kernel tree"
make -C linux-mister MiSTer_defconfig
# MiSTer_defconfig has CONFIG_MODVERSIONS off, so no full kernel build is needed.
# Official MiSTer kernels report "<version>-MiSTer" (uname -r); vermagic must match exactly.
# Setting LOCALVERSION also stops setlocalversion appending "+".
make -C linux-mister -j"$JOBS" LOCALVERSION="$LOCALVER" modules_prepare
KREL="$(make -s -C linux-mister LOCALVERSION="$LOCALVER" kernelrelease)"
echo "Kernel release: $KREL"

echo "== Driver source ($DRIVER_REF)"
if [ -d rtl8188fu/.git ]; then
  git -C rtl8188fu fetch -q origin
else
  git clone https://github.com/kelebek333/rtl8188fu.git
fi
git -C rtl8188fu checkout -q "$DRIVER_REF"
git -C rtl8188fu reset -q --hard "origin/$DRIVER_REF" 2>/dev/null || true

echo "== Building rtl8188fu.ko"
make -C rtl8188fu clean >/dev/null 2>&1 || true
make -C rtl8188fu -j"$JOBS" ARCH=arm CROSS_COMPILE="$CROSS_COMPILE" \
  KSRC="$WORK/linux-mister" KBUILD_MODPOST_WARN=1 modules
${CROSS_COMPILE}strip --strip-debug rtl8188fu/rtl8188fu.ko

echo "== Verifying"
modinfo rtl8188fu/rtl8188fu.ko > rtl8188fu/modinfo.txt
grep -q "^vermagic: *$KREL " rtl8188fu/modinfo.txt || { echo "vermagic mismatch"; cat rtl8188fu/modinfo.txt; exit 1; }
grep -qi 'v0BDApF179' rtl8188fu/modinfo.txt || { echo "0BDA:F179 alias missing"; exit 1; }

mkdir -p "$OUT"
cp rtl8188fu/rtl8188fu.ko rtl8188fu/firmware/rtl8188fufw.bin rtl8188fu/modinfo.txt "$OUT/"
echo "$KREL" > "$OUT/kernel_release.txt"
git -C linux-mister log -1 --format='%H %cd %s' > "$OUT/kernel_commit.txt"
git -C rtl8188fu log -1 --format='%H %cd %s' > "$OUT/driver_commit.txt"
(cd "$OUT" && sha256sum rtl8188fu.ko rtl8188fufw.bin > SHA256SUMS)

echo
echo "Done: $OUT"
grep -E '^(vermagic|filename)' "$OUT/modinfo.txt"
