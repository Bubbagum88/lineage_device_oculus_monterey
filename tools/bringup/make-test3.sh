#!/bin/sh
# Usage: make-test3.sh SRC_SYSTEM_IMG OUT_SYSTEM_IMG DIR_WITH_DIAG_FILES
# Copies SRC to OUT (if OUT doesn't exist yet) and puts the diagnostic files
# into OUT with their modes, owners and SELinux labels.
set -e
SRC=$1; OUT=$2; D=$3
[ -f "$OUT" ] || cp "$SRC" "$OUT"
printf 'u:object_r:system_file:s0\000' > /tmp/ctx_sys
debugfs -w "$OUT" <<EOF
rm /system/etc/init/lineage-diag.rc
rm /system/bin/lineage-diag.sh
write $D/lineage-diag.rc /system/etc/init/lineage-diag.rc
write $D/lineage-diag.sh /system/bin/lineage-diag.sh
set_inode_field /system/etc/init/lineage-diag.rc mode 0100644
set_inode_field /system/bin/lineage-diag.sh mode 0100755
set_inode_field /system/etc/init/lineage-diag.rc uid 0
set_inode_field /system/etc/init/lineage-diag.rc gid 0
set_inode_field /system/bin/lineage-diag.sh uid 0
set_inode_field /system/bin/lineage-diag.sh gid 2000
ea_set -f /tmp/ctx_sys /system/etc/init/lineage-diag.rc security.selinux
ea_set -f /tmp/ctx_sys /system/bin/lineage-diag.sh security.selinux
EOF
e2fsck -fn "$OUT"
