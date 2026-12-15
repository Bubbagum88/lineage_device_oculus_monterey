#!/bin/bash
# Step 3 (inside WSL): download LineageOS 17.1, add the Quest 1 tree, extract
# Meta's blobs from the stock system.img, build. Logs go to the Windows folder.
# Safe to re-run: repo sync and the build pick up where they stopped.
set -e
WIN=<PROJECT_DIR>
LOGS=$WIN/ports/lineageos/logs
IMG=$WIN/firmware/q1_firmware/extracted_lineage/system.img
SRC=~/lineage-17.1
mkdir -p "$LOGS" "$SRC"
cd "$SRC"

if [ ! -d .repo ]; then
  repo init -u https://github.com/LineageOS/android.git -b lineage-17.1 --depth=1
fi
repo sync -c -j8 --no-tags --no-clone-bundle 2>&1 | tee "$LOGS/sync.log"

if [ ! -d device/oculus/monterey ]; then
  git clone -b main https://github.com/Bubbagum88/lineage_device_oculus_monterey device/oculus/monterey
else
  git -C device/oculus/monterey pull --ff-only
fi

# Blobs: mount the stock image read-only and extract from it (no headset needed).
sudo mkdir -p /mnt/q1stock
mountpoint -q /mnt/q1stock || sudo mount -o ro,loop "$IMG" /mnt/q1stock
(cd device/oculus/monterey && ./extract-files.sh /mnt/q1stock) 2>&1 | tee "$LOGS/extract.log"
sudo umount /mnt/q1stock

# envsetup/lunch must run in this shell (not in a pipe), and they trip `set -e`.
set +e
source build/envsetup.sh
lunch lineage_monterey-userdebug > "$LOGS/lunch.log" 2>&1
cat "$LOGS/lunch.log"
set -o pipefail
m bacon -j$(nproc) 2>&1 | tee "$LOGS/build.log"
echo "Build finished. Output: $SRC/out/target/product/monterey/"
