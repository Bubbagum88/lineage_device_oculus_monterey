#!/bin/sh
# Usage: make-test5.sh STOCK_SYSTEM_IMG OUT_SYSTEM_IMG
# Adds Meta's stock libutils/liblog (StaticString16 + __android_log_buf_assert,
# strict supersets of ours) and AOSP HIDL/audio libs the vendor blobs need.
set -e
STOCK=$1; OUT=$2
T=/tmp/t5libs; rm -rf $T; mkdir -p $T/lib64 $T/lib
x() { debugfs -R "cat $1" "$STOCK" > "$2" 2>/dev/null; [ -s "$2" ] || { echo "missing in stock: $1"; exit 1; }; }
for l in libutils liblog; do x /system/lib64/$l.so $T/lib64/$l.so; x /system/lib/$l.so $T/lib/$l.so; done
for l in android.hardware.usb@1.0 android.hardware.usb@1.1 android.hardware.usb@1.2; do x /system/lib64/vndk-29/$l.so $T/lib64/$l.so; x /system/lib/vndk-29/$l.so $T/lib/$l.so; done
x /system/lib/vndk-29/android.hardware.usb.gadget@1.0.so $T/lib/android.hardware.usb.gadget@1.0.so
x /system/lib64/android.hardware.thermal@2.0.so $T/lib64/android.hardware.thermal@2.0.so
x /system/lib/android.hardware.thermal@2.0.so $T/lib/android.hardware.thermal@2.0.so
x /system/lib64/libaudioroute.so $T/lib64/libaudioroute.so
x /system/lib/vndk-29/libaudioroute.so $T/lib/libaudioroute.so
printf 'u:object_r:system_lib_file:s0\000' > /tmp/ctx_lib
CMDS=$T/cmds
: > $CMDS
for d in lib64 lib; do for f in $T/$d/*.so; do n=$(basename $f); p=/system/$d/$n
  echo "rm $p" >> $CMDS
  echo "write $f $p" >> $CMDS
  echo "set_inode_field $p mode 0100644" >> $CMDS
  echo "set_inode_field $p uid 0" >> $CMDS
  echo "set_inode_field $p gid 0" >> $CMDS
  echo "ea_set -f /tmp/ctx_lib $p security.selinux" >> $CMDS
done; done
debugfs -w -f $CMDS "$OUT" > $T/debugfs.log 2>&1
e2fsck -fn "$OUT"
ls -la $T/lib64 $T/lib
