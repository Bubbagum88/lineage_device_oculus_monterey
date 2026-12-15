#!/bin/sh
# Test 14 = test 13 + mode 0644 on the 24 vendor files test 10 copied in without
# setting a mode (they kept 0700 root from the copy, so nothing but root could read them).
set -e
IMG=$1
mkdir -p /tmp/t6
: > /tmp/t6/c14.txt
for f in \
 /system/vendor/lib64/android.hardware.audio.common-util.so \
 /system/vendor/lib64/android.hardware.audio.common@5.0-util.so \
 /system/vendor/lib64/libdrm.so /system/vendor/lib64/libeffectsconfig.so \
 /system/vendor/lib64/libkeymaster4support.so /system/vendor/lib64/libtinyxml.so \
 /system/vendor/lib/android.hardware.audio.common-util.so \
 /system/vendor/lib/android.hardware.audio.common@5.0-util.so \
 /system/vendor/lib/libdrm.so /system/vendor/lib/libeffectsconfig.so /system/vendor/lib/libtinyxml.so \
 /system/vendor/etc/permissions/android.hardware.audio.low_latency.xml \
 /system/vendor/etc/permissions/android.hardware.audio.pro.xml \
 /system/vendor/etc/permissions/android.hardware.bluetooth.xml \
 /system/vendor/etc/permissions/android.hardware.bluetooth_le.xml \
 /system/vendor/etc/permissions/android.hardware.opengles.aep.xml \
 /system/vendor/etc/permissions/android.hardware.usb.host.xml \
 /system/vendor/etc/permissions/android.hardware.vulkan.compute.xml \
 /system/vendor/etc/permissions/android.hardware.vulkan.level.xml \
 /system/vendor/etc/permissions/android.hardware.vulkan.version.xml \
 /system/vendor/etc/permissions/android.hardware.wifi.direct.xml \
 /system/vendor/etc/permissions/android.hardware.wifi.xml \
 /system/vendor/etc/permissions/android.software.sip.voip.xml ; do
  echo "sif $f mode 0100644" >> /tmp/t6/c14.txt
done
debugfs -w -f /tmp/t6/c14.txt "$IMG"
e2fsck -fn "$IMG"
