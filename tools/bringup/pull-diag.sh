#!/system/bin/sh
# Run as root on STOCK: copies /lineage-diag from the Lineage slot (system_b)
# to /sdcard/lineage-diag. Read-only mount.
D=/data/local/tmp/sb
B=$(readlink -f /dev/block/bootdevice/by-name/system_b)
echo "system_b = $B"
mkdir -p $D
mount -t ext4 -o ro "$B" $D || { echo "mount failed"; exit 1; }
rm -rf /sdcard/lineage-diag
cp -r $D/lineage-diag /sdcard/ && echo copied
ls -la /sdcard/lineage-diag
umount $D
