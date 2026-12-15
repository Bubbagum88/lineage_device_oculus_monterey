#!/bin/sh
# Test 13 = test 12 + lineage-diag.sh watchdog (keeps adb up for the whole boot,
# logs for the whole boot) + debug.hwui.renderer=skiavk. Old script: lineage-diag-test12.sh.
set -e
IMG=$1; D=$(dirname "$0")
mkdir -p /tmp/t6
put() { printf 'rm %s\nwrite %s/%s %s\nsif %s mode 0100%s\nsif %s uid 0\nsif %s gid %s\nea_set %s security.selinux "%s\\000"\n' "$2" "$D" "$1" "$2" "$2" "$3" "$2" "$2" "$4" "$2" "$5"; }
put lineage-diag.sh /system/bin/lineage-diag.sh 755 2000 u:object_r:system_file:s0 > /tmp/t6/c13.txt
debugfs -w -f /tmp/t6/c13.txt "$IMG"
e2fsck -fn "$IMG"
