#!/bin/sh
# Test 12 = test 11 + /data as ext4 in RAM (lineage-ramdata.sh run by init.monterey.rc
# just before mount_all --late; fstab loop7 entry, tmpfs fallback).
set -e
IMG=$1; D=$(dirname "$0")
put() { printf 'rm %s\nwrite %s/%s %s\nsif %s mode 0100%s\nsif %s uid 0\nsif %s gid %s\nea_set %s security.selinux "%s\\000"\n' "$2" "$D" "$1" "$2" "$2" "$3" "$2" "$2" "$4" "$2" "$5"; }
{
put lineage-ramdata.sh /system/bin/lineage-ramdata.sh 755 2000 u:object_r:system_file:s0
put fstab.monterey /fstab.monterey 640 2000 u:object_r:rootfs:s0
put init.monterey.rc /init.monterey.rc 750 2000 u:object_r:rootfs:s0
} > /tmp/t6/c12.txt
debugfs -w -f /tmp/t6/c12.txt "$IMG"
e2fsck -fn "$IMG"
