#!/bin/sh
# Test 11 = test 10 + vendor/build.prop gets the ~75 stock Meta vendor props our build lacked
# (persist.vendor.camera.hal=qcamera -> fixes sensors HAL "Invalid HalType", which blocked
# system_server waiting for ISensors; persist.vendor.ssr.restart_level, display CAC, audio).
set -e
IMG=$1; D=$(dirname "$0")
printf 'rm /system/vendor/build.prop\nwrite %s/vendor-build.prop /system/vendor/build.prop\nsif /system/vendor/build.prop mode 0100600\nsif /system/vendor/build.prop uid 0\nsif /system/vendor/build.prop gid 0\nea_set /system/vendor/build.prop security.selinux "u:object_r:vendor_file:s0\\000"\n' "$D" > /tmp/t6/c11.txt
debugfs -w -f /tmp/t6/c11.txt "$IMG"
e2fsck -fn "$IMG"
