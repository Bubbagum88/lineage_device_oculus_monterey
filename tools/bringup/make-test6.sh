#!/bin/sh
# Test 6 = test 5 image + USB HAL/usbd/health HAL disabled, diag script saves tombstones.
# Usage: sh make-test6.sh IMAGE   (edits IMAGE in place)
set -e
IMG=$1; D=$(dirname "$0")
put() { # src dest mode gid label
  printf 'rm %s\nwrite %s %s\nsif %s mode 0100%s\nsif %s uid 0\nsif %s gid %s\nea_set %s security.selinux "%s\\000"\n' \
    "$2" "$D/$1" "$2" "$2" "$3" "$2" "$2" "$4" "$2" "$5"
}
{
put android.hardware.usb@1.2-service.ovr.rc /system/vendor/etc/init/android.hardware.usb@1.2-service.ovr.rc 644 0 u:object_r:vendor_configs_file:s0
put android.hardware.health@2.0-service.monterey.rc /system/vendor/etc/init/android.hardware.health@2.0-service.monterey.rc 644 0 u:object_r:vendor_configs_file:s0
put usbd.rc /system/etc/init/usbd.rc 644 0 u:object_r:system_file:s0
put lineage-diag.sh /system/bin/lineage-diag.sh 755 2000 u:object_r:system_file:s0
# Undeclare the two HALs so the framework doesn't wait on them or lazy-start them:
# health falls back to Lineage healthd's IHealth/backup, USB to the legacy handler.
echo 'rm /system/vendor/etc/vintf/manifest/android.hardware.health@2.0-service.monterey.xml'
echo 'rm /system/vendor/etc/vintf/manifest/android.hardware.usb@1.2-service.xml'
} > /tmp/t6/cmds.txt
cat /tmp/t6/cmds.txt
debugfs -w -f /tmp/t6/cmds.txt "$IMG"
e2fsck -fn "$IMG"
