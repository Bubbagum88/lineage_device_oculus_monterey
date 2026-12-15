#!/bin/sh
# Test 7 = test 6 + the mount points and links stock has and our image lacks:
#   /system/vendor/firmware_mnt (modem partition: a540_zap GPU firmware, modem, ...)
#   /persist (private partition; mounted READ-ONLY for bring-up so calibration can't change)
#   /firmware -> /vendor/firmware_mnt (ueventd searches /firmware/image)
#   vendor/firmware links PROX_PS_* , cycle_stats.bin -> /persist, msadp -> block dev
# Usage: sh make-test7.sh IMAGE  (edits IMAGE in place)
set -e
IMG=$1; D=$(dirname "$0")
L() { printf 'symlink %s %s\nea_set %s security.selinux "%s\\000"\n' "$1" "$2" "$1" "$3"; }
{
printf 'mkdir /system/vendor/firmware_mnt\nsif /system/vendor/firmware_mnt mode 040755\nsif /system/vendor/firmware_mnt uid 0\nsif /system/vendor/firmware_mnt gid 2000\nea_set /system/vendor/firmware_mnt security.selinux "u:object_r:vendor_file:s0\\000"\n'
printf 'mkdir /persist\nsif /persist mode 040771\nsif /persist uid 1000\nsif /persist gid 1000\nea_set /persist security.selinux "u:object_r:persist_file:s0\\000"\n'
L /firmware /vendor/firmware_mnt u:object_r:rootfs:s0
for f in PROX_PS_CAL_VERSION PROX_PS_CANC PROX_PS_THDH PROX_PS_THDL; do L /system/vendor/firmware/$f /persist/$f u:object_r:vendor_file:s0; done
L /system/vendor/firmware/cycle_stats.bin /persist/battery/cycle_stats.bin u:object_r:vendor_file:s0
L /system/vendor/firmware/msadp /dev/block/bootdevice/by-name/msadp u:object_r:vendor_file:s0
printf 'rm /fstab.monterey\nwrite %s/fstab.monterey /fstab.monterey\nsif /fstab.monterey mode 0100640\nsif /fstab.monterey uid 0\nsif /fstab.monterey gid 2000\nea_set /fstab.monterey security.selinux "u:object_r:rootfs:s0\\000"\n' "$D"
} > /tmp/t6/c7.txt
cat /tmp/t6/c7.txt
debugfs -w -f /tmp/t6/c7.txt "$IMG"
e2fsck -fn "$IMG"
