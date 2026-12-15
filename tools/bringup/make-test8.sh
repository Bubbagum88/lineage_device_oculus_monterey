#!/bin/sh
# Test 8 = test 7 + fstab: modem (firmware) mount uses context=vendor_file, because our
# sepolicy has no firmware_file type (that's in Qualcomm's device sepolicy), so the mount failed.
set -e
IMG=$1; D=$(dirname "$0")
printf 'rm /fstab.monterey\nwrite %s/fstab.monterey /fstab.monterey\nsif /fstab.monterey mode 0100640\nsif /fstab.monterey uid 0\nsif /fstab.monterey gid 2000\nea_set /fstab.monterey security.selinux "u:object_r:rootfs:s0\\000"\n' "$D" > /tmp/t6/c8.txt
debugfs -w -f /tmp/t6/c8.txt "$IMG"
e2fsck -fn "$IMG"
