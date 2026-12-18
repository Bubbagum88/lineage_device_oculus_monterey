#!/bin/bash
# Build the Quest 1 kernel (Image.gz-dtb) from Meta's published GPL source plus the
# OS-independent patches from Quest1-SteamOS (MIT, nicolas-riera and sheazywi; see
# kernel/README.md), using the stock config. Output: <outdir>/Image.gz-dtb, to be
# tried instead of prebuilts/kernel. NOT run on a headset by the author of this script.
#
# usage: tools/kernel/build-kernel.sh <workdir> <outdir>
# Needs bc bison flex libssl-dev device-tree-compiler gcc git.
# Toolchain: Android's gcc 4.9 (the one Meta's tree builds with). Inside a LineageOS
# checkout it is prebuilts/gcc/linux-x86/aarch64/aarch64-linux-android-4.9; set
# CROSS_COMPILE (and CROSS_COMPILE_ARM32) to point elsewhere. This is adapted from
# Quest1-SteamOS tools/build-boot.sh (MIT).
set -eo pipefail
D=$(cd "$(dirname "$0")/../.." && pwd)
W=$(mkdir -p "$1" && cd "$1" && pwd); KO=$(mkdir -p "$2" && cd "$2" && pwd)
KREPO=https://github.com/facebookincubator/oculus-linux-kernel.git
KCOMMIT=6929f734ce0e602018790ff3a52dc7bad646af60 # oculus-quest-kernel-master
PATCHES="fan-curve fan-standby codec-resume-sync ion-pool-cap mdss-pipe-owner lse-fast-undef"

cd "$W"
if [ ! -d kernel/.git ]; then
	git init -q kernel
	git -C kernel fetch -q --depth 1 "$KREPO" $KCOMMIT
	git -C kernel checkout -q FETCH_HEAD
fi
git -C kernel reset -q --hard $KCOMMIT && git -C kernel clean -qfdx

# lse_emul.c needs to be built in; fan-standby applies on top of fan-curve
cp "$D/kernel/patches/lse_emul.c" kernel/arch/arm64/kernel/lse_emul.c
sed -i 's|^arm64-obj-$(CONFIG_ACPI).*|arm64-obj-y\t\t\t\t+= lse_emul.o\n&|' kernel/arch/arm64/kernel/Makefile
for p in $PATCHES; do git -C kernel apply "$D/kernel/patches/$p.patch"; done

# Kconfig sources Meta's unpublished drivers/staging/oculus/internal/: empty stand-ins.
# CONSEQUENCE: whatever internal/ held is not in this kernel (the stock binary has it).
mkdir -p kernel/drivers/staging/oculus/internal
touch kernel/drivers/staging/oculus/internal/Kconfig kernel/drivers/staging/oculus/internal/Makefile

export ARCH=arm64
: "${CROSS_COMPILE:=$ANDROID_BUILD_TOP/prebuilts/gcc/linux-x86/aarch64/aarch64-linux-android-4.9/bin/aarch64-linux-android-}"
: "${CROSS_COMPILE_ARM32:=$ANDROID_BUILD_TOP/prebuilts/gcc/linux-x86/arm/arm-linux-androideabi-4.9/bin/arm-linux-androideabi-}"
export CROSS_COMPILE CROSS_COMPILE_ARM32
export KBUILD_BUILD_USER=quest1 KBUILD_BUILD_HOST=lineage-monterey

rm -rf out && mkdir out
{ cat "$D/kernel/stock-kernel.config"; echo 'CONFIG_SYSTEM_TRUSTED_KEYS=""'; } > out/.config
make -C kernel O=$W/out olddefconfig >/dev/null
make -C kernel O=$W/out -j"$(nproc)" Image.gz-dtb > kernel.log 2>&1 || { grep -E 'error|Error' kernel.log | head -20; tail -20 kernel.log; exit 1; }
cp out/arch/arm64/boot/Image.gz-dtb out/.config "$KO/"
echo "built $KO/Image.gz-dtb ($(stat -c %s "$KO/Image.gz-dtb") bytes); stock prebuilt is $(stat -c %s "$D/prebuilts/kernel")"
