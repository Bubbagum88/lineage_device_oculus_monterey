# Bring-up kit: start here

Everything a helper needs to follow, reproduce or extend the LineageOS 17.1
bring-up on the Quest 1 (`monterey`) without a zip from the maintainer.
This is a **snapshot of 2026-12-15** (through test 23; test 24 is in progress
and will land in later commits). The device tree itself is the rest of this
repo; read [../DEV-PREVIEW.md](../DEV-PREVIEW.md) first for what the preview
is and is not.

Nothing here is a Meta binary or a system image. The scripts *consume* files
you extract from your own stock firmware or build yourself (see
"What is not in this repo").

## Rules that matter

1. **Never run `fastboot oem lock`.** It relocks the bootloader and the
   headset will not boot this build.
2. **Never flash XBL** and never touch the stock slot. Flash only the
   **inactive** slot (`boot_b` / `system_b` when stock is on `a`).
3. **Never pick "Factory data reset"** in stock recovery. If stock shows
   "Can't load Android system", choose **Try again** (see
   [DEV-PREVIEW.md](../DEV-PREVIEW.md)). `userdata` is shared between the
   slots, so a reset wipes your stock data. Lineage's `/data` is a RAM disk
   (`rootdir/bin/lineage-ramdata.sh`) precisely so stock `userdata` is never
   written.
4. Back up `persist` (the `private` partition, sensor calibration) before
   the first flash: [plans/first-boot-plan.md](plans/first-boot-plan.md) step 2.
5. Roll back: hold power + volume down for fastboot, then
   `fastboot set_active a && fastboot reboot`.
6. Only one person flashes at a time; coordinate before sending anyone a
   flash or reboot command.

## Flash and rollback

* [plans/first-boot-plan.md](plans/first-boot-plan.md): read-only checks,
  `persist` backup, flash of the inactive slot, rollback. Serial numbers and
  paths are placeholders (`<HEADSET_SERIAL>`, `<PROJECT_DIR>`); fill in your own.
* [plans/test2-plan.md](plans/test2-plan.md): why the first image looped
  (dm-verity, `veritykeyid`), and the fix.

## The test chain

Each test is the previous image plus one change, built by patching the
`system.img` with `debugfs` (no full rebuild). The header comment of every
script says exactly what it changes. Scripts live in
[../../tools/bringup/](../../tools/bringup/).

| Test | Change | Script |
|---|---|---|
| 1-2 | Boot loops on dm-verity; `veritykeyid` added to the boot cmdline | [test2-plan](plans/test2-plan.md) |
| 3 | Diagnostics script and rc put into the image | `make-test3.sh`, `lineage-diag.sh`, `lineage-diag.rc` |
| 4 | Patched `init.monterey.rc` (`fw_init` not run) | `make-test4.sh` |
| 5 | Meta's `libutils`/`liblog` (supersets of AOSP's) plus HIDL/audio libs | `make-test5.sh` |
| 6 | USB HAL, `usbd` and health HAL disabled; tombstones saved | `make-test6.sh` |
| 7-8 | Missing mount points (`firmware_mnt`, read-only `/persist`); fstab context fix | `make-test7.sh`, `make-test8.sh` |
| 9 | Gralloc mapper; SSR restart level | `make-test9.sh` |
| 10 | Remaining stock vendor files (debugfs command list in `test10-debugfs-cmds.txt`) | `make-test10.sh` |
| 11 | ~75 stock vendor props (fixes sensors HAL "Invalid HalType") | `make-test11.sh` |
| 12 | `/data` as ext4-on-loop in RAM | `make-test12.sh` |
| 13 | Diag watchdog keeps adb up for the whole boot | `make-test13.sh`, `lineage-diag.sh` |
| 14 | File modes on the 24 vendor files test 10 copied | `make-test14.sh` |
| 15 | AOSP `libutils`/`liblog` back system-wide; Meta's only for the composer | `make-test15.sh` |
| 16-21 | GL loader experiments, liblog/libutils swaps, diag and ramdata refreshes (debugfs command lists) | `make-test16.sh`, `make-test17..21.cmds` |
| 22 | Meta's `trackingservice` and libs: **failed**, Meta's `libosutils` over Lineage's broke every binary linking it | [results/test22-trackingservice.md](results/test22-trackingservice.md) |
| 23 | Meta's libs in a private `/system/lib64/oculus-tracking`, `libtrackshim` for the missing `PermissionController` symbol. Built; see the Lineage thread for flash status | `make-test23.cmds`, `tracking/` |
| 24 | In progress: root service (`betta_rootd`, see `betta_rootd/`) and display ORIENTATION_180 | not here yet |

`.cmds` files are `debugfs -w -f` command lists. They reference files with a
`@KIT@/` prefix; replace it with the folder that holds your copies of the
inputs (for example `sed -i 's#@KIT@#/path/to/kit#g' make-test23.cmds`).

Observation and status helpers:

* `lineage-status.ps1`: PowerShell snapshot or loop (`-Loop`) of boot state,
  focus, battery, temperature and fan over adb. Pass `-Serial` for your device.
* `wiz-step.ps1`: steps the setup wizard over adb.
* `pull-diag.sh`: from stock with root, copies `/lineage-diag` out of the
  Lineage slot (mounted read-only).

## Results and logs

* [results/vr-sensor-survey.md](results/vr-sensor-survey.md): SyncBoss streams, sensors HAL runs, nothing consumes the data yet.
* [results/test22-trackingservice.md](results/test22-trackingservice.md): what broke and the test 23 fix.
* [results/test19-status-loop.log](results/test19-status-loop.log): wizard to Settings, fan, thermals.
* [logs/](logs/): scrubbed excerpts (UI crash, test 11 recovery log, test 21 crash after reboot, adreno report, test 22 step 4). Full logs, tombstones and screenshots stay with the maintainer; ask if you need a specific one.

The serial number, IPs, names and Windows paths were blanked, and build
fingerprints carry `builder` for the build user.

## Where each topic is covered

| Topic | Where |
|---|---|
| Betta on Lineage (what Betta needs from the OS, decomp map) | [betta-quest `docs/LINEAGE-PORT.md`](https://github.com/Bubbagum88/betta-quest/blob/main/docs/LINEAGE-PORT.md), [`docs/LINEAGE-MAP.md`](https://github.com/Bubbagum88/betta-quest/blob/main/docs/LINEAGE-MAP.md) |
| Meta framework, services, what Lineage still needs | [quest1-DECOMP `research/meta-os/`](https://github.com/Bubbagum88/quest1-DECOMP/tree/main/research/meta-os) (`meta-framework-map.md`, `lineageos-meta-vr-stack.md`, `lineage-decomp-coverage.md`) |
| SyncBoss and tracking camera specs | quest1-DECOMP `research/meta-os/specs/` (`syncboss-protocol.md`, `tracking-camera-capture.md`, display CAC spec) |
| Head and controller tracking research | quest1-DECOMP [`research/tracking/`](https://github.com/Bubbagum88/quest1-DECOMP/tree/main/research/tracking) |
| Reference for a Quest 1 tracking daemon and scanout compositor | [nicolas-riera/Quest1-SteamOS](https://github.com/nicolas-riera/Quest1-SteamOS) (`src/q1track/q1trackd.c`, `src/ovrstub/ovrstub.c`) |
| Monado (OpenXR) on Lineage | Plan is in a private document; ask the maintainer for the current link or a copy. Summary: Monado's Android out-of-process runtime plus a pose daemon fed by the tracking service; Vulkan first, GLES planned. |
| Root service for Betta | `betta_rootd/` in this repo |

Work is split between parallel threads (bring-up and flashing, Betta on
Lineage, Monado, controller pairing). Only the bring-up thread issues
flash and reboot commands; the others route headset needs through it.

## What is not in this repo

* `system.img` / `boot.img` and every other image. Build them from this tree
  (`tools/gcp/`) or ask the maintainer for the preview image.
* Meta binaries: `trackingservice`, `libosutils.so`, `libtrackingengines.so`,
  Meta's `libutils`/`liblog`/GL loader. Extract them from your own stock
  firmware (`debugfs -R "cat /system/lib64/..." stock-system.img`, as the
  `make-test*.sh` scripts do).
* Raw logs, tombstones, screenshots, `oculus_tokens.txt` or any credentials.

The `tools/bringup/host-build/` scripts set up a WSL Ubuntu 20.04 build host
(`<PROJECT_DIR>` and `<WSL_DIR>` are placeholders). `tools/gcp/` is the cloud
build loop.
