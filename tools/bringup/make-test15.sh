#!/bin/sh
# Test 15 = test 14 + rules out Meta's libutils/liblog system-wide (sheazywi's idea):
# AOSP libutils.so/liblog.so back in /system/lib64; Meta's copies only in
# /vendor/lib64/meta, used by the composer alone via LD_LIBRARY_PATH in its rc.
set -e
IMG=$1; D=$(cd "$(dirname "$0")" && pwd)/test15
put() { printf 'rm %s\nwrite %s/%s %s\nsif %s mode 0100%s\nsif %s uid 0\nsif %s gid %s\nea_set %s security.selinux "%s\\000"\n' "$2" "$D" "$1" "$2" "$2" "$3" "$2" "$2" "$4" "$2" "$5"; }
{
put aosp-libutils.so /system/lib64/libutils.so 644 0 u:object_r:system_lib_file:s0
put aosp-liblog.so /system/lib64/liblog.so 644 0 u:object_r:system_lib_file:s0
printf 'mkdir /system/vendor/lib64/meta\nsif /system/vendor/lib64/meta mode 040755\nsif /system/vendor/lib64/meta uid 0\nsif /system/vendor/lib64/meta gid 2000\nea_set /system/vendor/lib64/meta security.selinux "u:object_r:vendor_file:s0\\000"\n'
put meta-libutils.so /system/vendor/lib64/meta/libutils.so 644 0 u:object_r:vendor_file:s0
put meta-liblog.so /system/vendor/lib64/meta/liblog.so 644 0 u:object_r:vendor_file:s0
put composer.rc /system/vendor/etc/init/android.hardware.graphics.composer@2.1-service.monterey.rc 644 0 u:object_r:vendor_configs_file:s0
} > /tmp/t6/c15.txt
debugfs -w -f /tmp/t6/c15.txt "$IMG"
e2fsck -fn "$IMG"
