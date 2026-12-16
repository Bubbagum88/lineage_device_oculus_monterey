# Tracking bring-up: changes to fold into the device tree

Every change made to the Lineage image or by hand on the headset while
bringing up Meta's trackingservice is listed here, so it can be added to the
device tree and the build instead of living only in test images.
Status: IMAGE = patched into a test image only, TREE = in this repo,
HAND = done by hand on a running headset (not in any image).

| Test | Change | Status |
|---|---|---|
| 23 | /system/bin/trackingservice, trackingservice.rc (setenv LD_LIBRARY_PATH + LD_PRELOAD), 25 Meta libs in /system/lib64/oculus-tracking, libtrackshim.so | IMAGE |
| 24 | ro.surface_flinger.primary_display_orientation=ORIENTATION_180 in vendor build.prop | IMAGE + TREE (`vendor.prop`, untested as a build) |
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

## Tests 39 and later (12-15 loop, drops of Monado)

| Test | Change | Status |
|---|---|---|
| 39 | `track_watch.sh` v2 (sha256 2ca6489a...): waits for HMDCalibration, then for a controller on the radio, restarts trackingservice once; logs to /data/local/tmp/track_watch.log and sets `logcat -G 16M`. Old watcher counted `grep ' connected$'` with a SPACE, but `syncboss_input_tool --list` prints a TAB before "connected", so it never fired. Cold boot: both hands tracked about 17 s after the radio. Now in `rootdir/bringup/track_watch.sh` | IMAGE (test 39 image) + TREE |
| 39 | Monado client lib renamed `libopenxr.monado.so` (Android namespace rule lib<name>.<company>.so) in /system/lib64, `/system/etc/public.libraries-monado.txt` = `libopenxr.monado.so`, active_runtime.json `library_path` = `libopenxr.monado.so` (files in `rootdir/bringup/monado/`). The old name `libopenxr_monado.so` made zygote abort | HAND (live) + TREE (config files) |
| loop | Monado is now installed by `adb install -r` of a stable-key APK (cert sha256 502f410b..., keystore kept off the repo): `/system/priv-app/Monado/Monado.apk` + `lib/arm64/libmonado-service.so` + `/system/lib64/libopenxr.monado.so`. A plain in-place replace of the system APK leaves stale package state (icon crash). Drops 6 to 13, latest installed live: drop13 (APK b0256f6d..., service lib 91ebd6bc..., client lib 4763ea83...), drop11 flipped the picture upright (view rendered rotated 180 degrees because SF already applies ORIENTATION_180) | HAND (live installs) |
| loop | q1posed: /dev/q1track is created by q1posed itself (mode 0755), poses 0644, haptics 0666 | HAND |
| loop | Lock screen off: `locksettings set-disabled true`, `settings put secure lockscreen.disabled 1`, `settings put system screen_off_timeout 2147483647`, `svc power stayon true` (stay_on_while_plugged_in 7). Tree: `overlay/` sets config_disableLockscreenByDefault | HAND + TREE (overlay UNTESTED) |
| loop | Betta r304 to r316 installed with `adb install -r` (debug key). Betta set as home live: `cmd package set-home-activity io.github.bubbagum88.betta/io.github.bubbagum88.questshell.HomeSlot` (revert `com.android.launcher3/.lineage.LineageLauncher`) | HAND |
| loop | OpenXR registration files (`active_runtime.json`, `public.libraries-monado.txt`, privapp permissions for Monado and Betta) installed by `vr-runtime.mk` (opt-in `MONTEREY_VR_STACK=true`) | TREE (untested as a build) |
| loop | `track_watch.sh` publishes `vendor.q1.tracking.state` / `vendor.q1.tracking.controllers`; init files and scripts installed by `vr-tracking.mk` (opt-in `MONTEREY_VR_STACK=true`) | TREE (host-tested with fake tools; not run on a headset) |

Not in the tree on purpose: Monado/Betta APKs and libs (hashes above), Meta binaries.
Open: health HAL aborts every 5 s (needs the telemetry stub), calibrationserver.rc `shutdown delayed 5` parse error, ovrstub.log never created, SELinux still permissive.
