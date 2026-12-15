# First boot of LineageOS 17.1 on the Quest 1

This plan uses the bring-up build (PR #17):
- /data lives in RAM, so the stock data is never touched
- /vision is not mounted
- adb works without a key prompt

It flashes the **inactive** slot only. Meta's OS stays on the active slot.

**Never run `fastboot oem lock`.** It would relock the bootloader, and the
headset would not boot this build.

Commands are for the desktop (PowerShell) with the headset on USB.

## 1. Read-only checks (headset in the stock OS)

```
cd <PROJECT_DIR>\tools\platform-tools
.\adb -s <HEADSET_SERIAL> shell getprop ro.boot.slot_suffix
.\adb -s <HEADSET_SERIAL> shell getprop ro.boot.verifiedbootstate
.\adb -s <HEADSET_SERIAL> shell getprop ro.build.version.incremental
```

What to expect:
- `slot_suffix` gives the active slot, `_a` or `_b`. We flash the **other**
  one; below, `OTHER` means that letter (`a` or `b`).
- `verifiedbootstate` should say `orange`, which means unlocked.

## 2. Back up /persist (sensor calibration), with root

```
cd <PROJECT_DIR>\tools\platform-tools
.\adb -s <HEADSET_SERIAL> shell su -c 'dd if=/dev/block/bootdevice/by-name/private of=/sdcard/persist-backup-20261120.img'
.\adb -s <HEADSET_SERIAL> pull /sdcard/persist-backup-20261120.img ..\..\artifacts\
```

The bring-up build mounts /persist the same way stock does. This backup is
in case anything goes wrong.

## 3. Flash the inactive slot

Put `boot.img` and `system.img` from `gs://namey/results-20261121-0018/` (the bring-up build) in
`ports\lineageos\images\`. Then:

```
cd <PROJECT_DIR>\tools\platform-tools
.\adb -s <HEADSET_SERIAL> reboot bootloader
.\fastboot devices
.\fastboot getvar unlocked
.\fastboot getvar current-slot
.\fastboot flash boot_OTHER ..\..\ports\lineageos\images\boot.img
.\fastboot flash system_OTHER ..\..\ports\lineageos\images\system.img
.\fastboot set_active OTHER
.\fastboot reboot
```

Before flashing, check two things:
- `unlocked` must say `yes`. If it doesn't, stop.
- `current-slot` must match step 1.

## 4. Watch it

The first boot takes a few minutes. In a second window:

```
cd <PROJECT_DIR>\tools\platform-tools
.\adb wait-for-device
.\adb logcat -b all > ..\..\ports\lineageos\logs\firstboot-logcat.txt
```

If adb shows up, the system has started. Also save these:

```
cd <PROJECT_DIR>\tools\platform-tools
.\adb shell dmesg > ..\..\ports\lineageos\logs\firstboot-dmesg.txt
.\adb shell getprop > ..\..\ports\lineageos\logs\firstboot-props.txt
```

## 5. Going back to stock

- If it restarts over and over, the bootloader gives up after a few tries
  and boots the stock slot by itself.
- At any time, you can switch back by hand. Hold power + volume down to
  reach fastboot, then:

```
cd <PROJECT_DIR>\tools\platform-tools
.\fastboot set_active ACTIVE
.\fastboot reboot
```

`ACTIVE` is the letter from step 1.

After a failed boot, also run `.\fastboot getvar slot-unbootable:OTHER`.

Once back in stock, the kernel log of the failed boot may be in pstore:

```
cd <PROJECT_DIR>\tools\platform-tools
.\adb -s <HEADSET_SERIAL> shell su -c 'ls /sys/fs/pstore; cat /sys/fs/pstore/console-ramoops*' > ..\..\ports\lineageos\logs\firstboot-pstore.txt
```

## Notes

- The inactive slot's own firmware (modem, etc.) may be an older Meta
  version than the active slot's. If Wi-Fi or other firmware misbehaves only
  there, that is a likely cause.
- Flashing system to the inactive slot replaces whatever older Meta build
  was there. The active slot is unchanged.
