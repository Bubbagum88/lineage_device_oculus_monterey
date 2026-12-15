#!/system/bin/sh
#
# SPDX-FileCopyrightText: The LineageOS Project
# SPDX-License-Identifier: Apache-2.0
#
# Bring-up only: /data as a fresh ext4 filesystem kept in RAM, so the stock
# userdata is never touched. Plain tmpfs has no user.* xattrs, which
# PackageManager needs. Run by init.monterey.rc before mount_all --late.

k() { echo "lineage-ramdata: $*" > /dev/kmsg; }
R=/mnt/ramdata
mkdir -p $R
mount -t tmpfs -o size=2700m,mode=0700 tmpfs $R || { k "tmpfs failed"; exit 1; }
truncate -s 2560M $R/data.img || { k "truncate failed"; exit 1; }
[ -b /dev/block/loop7 ] || mknod /dev/block/loop7 b 7 7
losetup /dev/block/loop7 $R/data.img || { k "losetup failed"; exit 1; }
mke2fs -q -t ext4 -b 4096 -O ^has_journal /dev/block/loop7 && k "data.img ready on loop7" || k "mke2fs failed"
