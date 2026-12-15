# LineageOS 17.1 on Quest 1: test 2 (verity fix)

## Why test 1 looped (verified from Meta's kernel source)

Meta's bootloader maps `system` through the kernel's `android-verity` target.
In `drivers/md/dm-android-verity.c` (facebookincubator/oculus-linux-kernel,
branch oculus-quest-kernel-master), `android_verity_ctr()`:

1. No `veritykeyid=` on the cmdline and not an eng build -> `handle_error()`
   -> `kernel_restart("dm-verity device corrupted")`. That is the "Your device
   is corrupt" screen + loop. Test 1's boot.img had no `veritykeyid`
   (stock has `veritykeyid=id:cc158dc3bf03e76f1e4f8e38b2841cb9f2d421e4`).
2. With `veritykeyid`, it reads verity metadata from the last 32 KB of the
   partition. Our system.img fills the whole 2684354560-byte partition and
   its last 32 KB are zeros (checked), so the metadata is invalid, and
   with `androidboot.verifiedbootstate=orange` (unlocked) it logs
   "Allow invalid metadata when unlocked" and maps system linearly.

Fix: main commit 79e6984 (PR #18). Only boot.img changes.

## Files

| File | SHA-256 |
|---|---|
| boot-veritykeyid-20261201.img (release boot.img + `veritykeyid`, rebuilt byte-exact from the release) | `135b55cbbcc6f48098734a622f7ea39fc8bbdd96bee752a0593022202a41e143` |
| system.img (unchanged from release bringup-20261121) | `6082590dcae90353646114f2dd9acbc9c15157c1d9592cd87d9396e2a3d333a4` |

Both are in `<PROJECT_DIR>\ports\lineageos\images\`
(system.img is `results-20261121-0018_system.img`).

## Other checks done on the image (2026-12-14)

- Stock kernel has CONFIG_PSTORE_CONSOLE and PSTORE_PMSG: a failed boot's
  kernel log (and some logcat) can be read from stock afterwards.
- Split sepolicy hashes match (plat vs precompiled), so init won't need to
  compile policy at boot. SELinux permissive (userdebug honours it).
- fstab: system as `/`, /data on tmpfs, /vision not mounted, no verify flags.
- adb: `ro.adb.secure=0`, stock USB configfs rc present.

Not knowable without a boot: whether Meta's hwcomposer runs under AOSP
SurfaceFlinger (no picture != no boot; adb should still appear).

## 1. Read-only preflight (stock OS, nothing changes)

```
cd <PROJECT_DIR>\tools\platform-tools
.\adb -s <HEADSET_SERIAL> shell getprop ro.boot.slot_suffix
.\adb -s <HEADSET_SERIAL> shell getprop ro.boot.verifiedbootstate
.\adb -s <HEADSET_SERIAL> shell getprop ro.boot.veritymode
.\adb -s <HEADSET_SERIAL> shell su -c 'sha256sum /dev/block/bootdevice/by-name/abl_a /dev/block/bootdevice/by-name/abl_b /dev/block/bootdevice/by-name/modem_a /dev/block/bootdevice/by-name/modem_b'
.\adb -s <HEADSET_SERIAL> shell su -c 'dd if=/dev/block/bootdevice/by-name/private of=/sdcard/persist-backup-20261214.img'
.\adb -s <HEADSET_SERIAL> shell su -c 'dd if=/dev/block/bootdevice/by-name/boot_b of=/sdcard/boot_b-backup-20261214.img'
.\adb -s <HEADSET_SERIAL> pull /sdcard/persist-backup-20261214.img ..\..\artifacts\
.\adb -s <HEADSET_SERIAL> pull /sdcard/boot_b-backup-20261214.img ..\..\artifacts\
```

Expect `_a`, `orange`, and `enforcing` (anything else, stop and send it).

## 2. Flash slot b (REBOOTS the headset)

```
cd <PROJECT_DIR>\tools\platform-tools
.\adb -s <HEADSET_SERIAL> reboot bootloader
.\fastboot getvar unlocked
.\fastboot getvar current-slot
.\fastboot flash boot_b ..\..\ports\lineageos\images\boot-veritykeyid-20261201.img
.\fastboot flash system_b ..\..\ports\lineageos\images\results-20261121-0018_system.img
.\fastboot set_active b
.\fastboot reboot
```

Stop if `unlocked` isn't `yes` or `current-slot` isn't `a`.
Never `fastboot oem lock`. Nothing touches slot a, XBL or ABL.

## 3. Watch (about 3 minutes max: the fan stays off until the display is on)

```
cd <PROJECT_DIR>\tools\platform-tools
.\adb wait-for-device
.\adb logcat -b all -d > ..\..\ports\lineageos\logs\test2-logcat.txt
.\adb shell dmesg > ..\..\ports\lineageos\logs\test2-dmesg.txt
.\adb shell getprop > ..\..\ports\lineageos\logs\test2-props.txt
```

## 4. Back to stock (REBOOTS)

Hold power until off, then power + volume down for fastboot:

```
cd <PROJECT_DIR>\tools\platform-tools
.\fastboot getvar slot-unbootable:b
.\fastboot set_active a
.\fastboot reboot
```

Then grab the failed boot's log:

```
cd <PROJECT_DIR>\tools\platform-tools
.\adb -s <HEADSET_SERIAL> shell su -c 'ls /sys/fs/pstore; cat /sys/fs/pstore/console-ramoops*' > ..\..\ports\lineageos\logs\test2-pstore.txt
.\adb -s <HEADSET_SERIAL> shell su -c 'cat /sys/fs/pstore/pmsg-ramoops*' > ..\..\ports\lineageos\logs\test2-pmsg.bin
```

If stock shows "Your device is corrupt" after this, the eio flag got set;
`adb reboot "dm-verity enforcing"` is the standard Qualcomm clear (not yet
proven on a Quest).
