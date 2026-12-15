#!/system/bin/sh
#
# SPDX-FileCopyrightText: The LineageOS Project
# SPDX-License-Identifier: Apache-2.0
#
# /data for LineageOS on a Quest 1 that keeps stock on the other slot.
# Stock's userdata stays stock's (FBE-encrypted, never formatted here). It is
# mounted at /mnt/lineage-userdata, and LineageOS's /data is an ext4 image
# file on it, /data/lineage/data.img as stock sees it (made from rooted
# stock: lineage-make-data.sh). Without that file /data falls back to a fresh
# ext4 in RAM (nothing persists). Either way /data is ext4 on loop7 (see
# fstab.monterey). Run by init.monterey.rc before mount_all --late.

k() { echo "lineage-data: $*" > /dev/kmsg; }
[ -b /dev/block/loop7 ] || mknod /dev/block/loop7 b 7 7

U=/mnt/lineage-userdata
IMG=$U/lineage/data.img
mkdir -p $U
if mount -t ext4 -o noatime,nosuid,nodev,noauto_da_alloc /dev/block/bootdevice/by-name/userdata $U; then
    if [ -f $IMG ] && losetup /dev/block/loop7 $IMG; then
        k "persistent /data: $IMG on loop7 ($(du -h $IMG | cut -f1) used)"
        exit 0
    fi
    k "no usable $IMG; falling back to RAM"
    umount $U
else
    k "userdata mount failed; falling back to RAM"
fi

R=/mnt/ramdata
mkdir -p $R
mount -t tmpfs -o size=2700m,mode=0700 tmpfs $R || { k "tmpfs failed"; exit 1; }
truncate -s 2560M $R/data.img || { k "truncate failed"; exit 1; }
losetup /dev/block/loop7 $R/data.img || { k "losetup failed"; exit 1; }
mke2fs -q -t ext4 -b 4096 -O ^has_journal /dev/block/loop7 && k "RAM data.img ready on loop7" || k "mke2fs failed"
