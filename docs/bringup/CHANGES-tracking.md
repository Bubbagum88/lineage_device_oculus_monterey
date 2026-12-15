# Tracking bring-up: changes to fold into the device tree

Every change made to the Lineage image or by hand on the headset while
bringing up Meta's trackingservice is listed here, so it can be added to the
device tree and the build instead of living only in test images.
Status: IMAGE = patched into a test image only, TREE = in this repo,
HAND = done by hand on a running headset (not in any image).

| Test | Change | Status |
|---|---|---|
| 23 | /system/bin/trackingservice, trackingservice.rc (setenv LD_LIBRARY_PATH + LD_PRELOAD), 25 Meta libs in /system/lib64/oculus-tracking, libtrackshim.so | IMAGE |
| 24 | ro.surface_flinger.primary_display_orientation=ORIENTATION_180 in vendor build.prop | IMAGE |
| 24 | betta_rootd, su, rc, conf | TREE (PR 20 + later commits) |
| 24 | cameramuxmodeservice + rc + /system/etc/cameramuxmode/config.json | IMAGE |
| 24 | wrappers for pairing_ctl, trackinginterface_cli, controller_input_settings | IMAGE |
| 25 | libossdk + 6 deps in the private lib dir | IMAGE |
| 26 | /vision dir + vision.rc (bind mount from /data/lineage-vision) | IMAGE |
| 28 | libhexagon.so, libadsprpc_system.so in the private lib dir | IMAGE |
| 30 | ovrstub (/system/bin, user system, rc) | IMAGE |
| 30 | q1posed (/system/bin, rc disabled, root) | IMAGE |
| 30 | stereo boot logos meta_logo-L/R/plain .png in /system/etc | IMAGE |

Rule: any change tried by hand (pushed lib, stub, directory, property, rc
line) gets a row here with status HAND when tried and TREE once committed.
