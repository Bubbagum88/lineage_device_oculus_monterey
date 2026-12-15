#!/bin/sh
# Test 9 = test 8 + Meta/QTI gralloc mapper (composer: "failed to get mapper 2.0 service")
#   + diag: ssr restart_level RELATED (modem crash no longer reboots), keep previous boot's logs.
set -e
IMG=$1; D=$(dirname "$0")
{
for a in lib64 lib; do
  t=/system/vendor/$a/hw/android.hardware.graphics.mapper@2.0-impl-2.1.so
  printf 'write %s/meta-libs/mapper-impl-%s.so %s\nsif %s mode 0100644\nsif %s uid 0\nsif %s gid 0\nea_set %s security.selinux "u:object_r:same_process_hal_file:s0\\000"\n' "$D" $a $t $t $t $t $t
done
printf 'rm /system/bin/lineage-diag.sh\nwrite %s/lineage-diag.sh /system/bin/lineage-diag.sh\nsif /system/bin/lineage-diag.sh mode 0100755\nsif /system/bin/lineage-diag.sh uid 0\nsif /system/bin/lineage-diag.sh gid 2000\nea_set /system/bin/lineage-diag.sh security.selinux "u:object_r:system_file:s0\\000"\n' "$D"
} > /tmp/t6/c9.txt
debugfs -w -f /tmp/t6/c9.txt "$IMG"
e2fsck -fn "$IMG"
