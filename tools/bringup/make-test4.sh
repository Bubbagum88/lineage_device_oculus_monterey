#!/bin/sh
# Usage: make-test4.sh SRC_SYSTEM_IMG OUT_SYSTEM_IMG DIR_WITH_FILES
# Like make-test3.sh, plus the patched init.monterey.rc (fw_init not run).
set -e
SRC=$1; OUT=$2; D=$3
[ -f "$OUT" ] || cp "$SRC" "$OUT"
printf 'u:object_r:system_file:s0\000' > /tmp/ctx_sys
printf 'u:object_r:rootfs:s0\000' > /tmp/ctx_root
debugfs -w "$OUT" <<EOF
rm /system/etc/init/lineage-diag.rc
rm /system/bin/lineage-diag.sh
rm /init.monterey.rc
write $D/lineage-diag.rc /system/etc/init/lineage-diag.rc
write $D/lineage-diag.sh /system/bin/lineage-diag.sh
write $D/init.monterey.rc /init.monterey.rc
set_inode_field /system/etc/init/lineage-diag.rc mode 0100644
set_inode_field /system/bin/lineage-diag.sh mode 0100755
set_inode_field /init.monterey.rc mode 0100750
set_inode_field /system/etc/init/lineage-diag.rc uid 0
set_inode_field /system/etc/init/lineage-diag.rc gid 0
set_inode_field /system/bin/lineage-diag.sh uid 0
set_inode_field /system/bin/lineage-diag.sh gid 2000
set_inode_field /init.monterey.rc uid 0
set_inode_field /init.monterey.rc gid 2000
ea_set -f /tmp/ctx_sys /system/etc/init/lineage-diag.rc security.selinux
ea_set -f /tmp/ctx_sys /system/bin/lineage-diag.sh security.selinux
ea_set -f /tmp/ctx_root /init.monterey.rc security.selinux
EOF
e2fsck -fn "$OUT"
