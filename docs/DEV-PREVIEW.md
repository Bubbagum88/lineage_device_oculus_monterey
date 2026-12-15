# LineageOS 17.1 on the Quest 1: dev preview

For developers comfortable with `fastboot` and unlocked Quest 1s. This is
bring-up work, not a usable OS.

## What it is

- LineageOS 17.1 (Android 10) that boots to the setup wizard on **slot b**.
- Stock Meta OS on **slot a** and your stock data are not touched: `/data` is
  a RAM disk on LineageOS, so nothing is saved across reboots.
- Flat 2D Android only. No head or controller tracking, no VR.
- The preview image is the 2026-11-21 build patched by hand during bring-up
  (every patch is now in this tree). It also has a debug script, not part of
  this tree, that brings up adb (as root) within seconds of boot and saves
  logs to the system partition (`/lineage-diag`).

Not verified yet: Wi-Fi, audio, Bluetooth, sensors, battery reporting.
SELinux is permissive.

## Before you start

- Unlocked bootloader. **Never run `fastboot oem lock`.**
- Back up `boot_b`, `system_b` and `persist` first (with root on stock:
  `dd` over adb).
- Know which slot is active (`fastboot getvar current-slot`). Stock should be
  `a`. If your stock is on `b`, swap `b` and `a` everywhere below.
- The bootloader (ABL) is per slot. If slot b's ABL is older or newer than
  slot a's, results can differ from ours.

## Flash (slot b)

```
fastboot getvar current-slot
fastboot flash boot_b boot.img
fastboot flash system_b system.img
fastboot set_active b
fastboot reboot
```

You should see the Oculus logo, then the LineageOS animation, then the setup
wizard. adb comes up within a few seconds; `adb shell getprop sys.boot_completed`
prints `1` when boot is done.

## Get back to stock

Hold **power + volume down** to reach fastboot, then:

```
fastboot set_active a
fastboot reboot
```

### If stock shows "Can't load Android system"

If LineageOS gives up, it leaves a "boot to recovery" request in the `misc`
partition, which both slots share, so stock's recovery may come up once with
**"Can't load Android system. Your data may be corrupt."** Your data is fine.
Pick **Try again**. **Never pick "Factory data reset"**: userdata is shared,
so it would wipe your stock data.

## Logs

On LineageOS: `adb pull /lineage-diag` (dmesg, logcat, props, processes,
tombstones; `prev/` has the previous boot). From stock with root you can read
them by mounting `system_b` read-only.

## Known issues

- `/data` is in RAM: every boot is a first boot.
- Meta's health HAL is not used (it needs Meta's telemetry service); healthd
  provides battery health.
- The test images use Meta's `libutils` and `liblog` because Meta's display
  blobs need functions AOSP's lack; the source fix is still to do.
