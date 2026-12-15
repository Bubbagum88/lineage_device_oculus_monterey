#!/bin/sh
# Test 16 = test 15 + Meta's stock GL loader libs in /system/lib64 (libEGL, libGLESv1_CM,
# libGLESv2, libGLESv3) and Meta's libgraphicsenv (a superset of AOSP's; Meta's libEGL
# needs GraphicsEnv::getAppPackageName). Tests whether the AOSP loader leaves the Adreno
# driver in its stub mode ("Adreno (TM) 4XX, OpenGL ES 3.0").
set -e
IMG=$1; D=$(cd "$(dirname "$0")" && pwd)/test16
put() { printf 'rm %s\nwrite %s/%s %s\nsif %s mode 0100%s\nsif %s uid 0\nsif %s gid %s\nea_set %s security.selinux "%s\\000"\n' "$2" "$D" "$1" "$2" "$2" "$3" "$2" "$2" "$4" "$2" "$5"; }
{
for l in libEGL libGLESv1_CM libGLESv2 libGLESv3 libgraphicsenv; do
  put $l.so /system/lib64/$l.so 644 0 u:object_r:system_lib_file:s0
done
} > /tmp/t6/c16.txt
debugfs -w -f /tmp/t6/c16.txt "$IMG"
e2fsck -fn "$IMG"
