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
| 30 | stereo boot logos meta_logo-L/R/plain .png in /system/etc | dropped in 31 (Lineage uses AOSP bootanimation) |
| 31 | vrfocusserver + rc (service vrfocus, root, private env) | IMAGE (head tracking works) |
| 31 | /system/media/bootanimation.zip = side-by-side stereo version (boot-logo thread) | IMAGE |
| 32 | calibrationserver + rc (service calibration_svr, /persist/calibration dirs) + /system/etc/calibration/distortion-mesh.bin (stock) | IMAGE |
| 32 | q1posed rc: start `q1posed serve 500` when trackingservice is running | IMAGE |
| 32 | bootanimation = stereo Lineage anim, variant A | IMAGE |
| 33 | calibration_svr before trackingservice (rc `on property:init.svc.calibration_svr=running` -> start trackingservice) | IMAGE, cold boot not yet verified |
| 34 | bootanimation = FINAL measured 2880x800, 50 px inward (md5 1b3f6dbb...), now PRODUCT_COPY_FILES in device.mk | IMAGE + TREE |
| 35 | trackingservice start waits for the HMDCalibration binder service (new /system/bin/track_wait.sh run by rc service trk_wait; trackingservice.rc trigger now starts trk_wait). Test 34 cold boot: trackingservice started too early, `ls` None connected until a manual restart | IMAGE, cold boot to verify |
| 36 | Monado runtime in /system (priv-app APK, libs, active_runtime.json, privapp permissions); see IMAGE-CONTENTS-T36-T37.md | IMAGE, untested |
| 37 | Betta 0.38 priv-app + privapp permissions (debug key) | IMAGE, untested |
| 38 | WORKAROUND: trk_watch service (track_watch.sh + trackwatch.rc) restarts trackingservice when the SyncBoss HAL reports more connected controllers than it lists. Finding (test 35 dmesg + hand tests): start order is right (calibration_svr 4.4 s, trk_wait, trackingservice 7.8 s) but trackingservice only lists controllers connected when it starts; /dev/q1track/controllers and ovrstub.log do not exist, so ovrstub's announce path is not what feeds it. Real cause open | IMAGE, untested |

Rule: any change tried by hand (pushed lib, stub, directory, property, rc
line) gets a row here with status HAND when tried and TREE once committed.
