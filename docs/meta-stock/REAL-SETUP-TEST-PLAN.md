# Plan: Meta's real first-time setup on slot b, no bypass

Status: plan only. Nothing here has been run. Marks: **seen** (headset or log), **read** (image, boot image or decompiled code), **inferred**.

## What skips setup today

Image 31 does not skip setup. Its flags are `SETUP_BLOCK=0` and `NUX_OTA_DISABLE=0`, so no script writes a setup flag (read). The skip is stored data: the flags we set by hand long ago, in slot b's `/data`.

Slot b's `/data` is one file, `lineage/data.img`, on the userdata partition (read; 7.8 GB `/data` seen on image 30).

## The approach: a second, empty `/data`

Do not clear any flag. Build **image 32**: image 31 with one change to `lineage-ramdata.sh`, so it uses `lineage/data-setup.img` and creates it (8 GB ext4) when missing. If it cannot create it, it uses RAM, never the old file.

- Meta's setup starts from true first boot, like image 11, which reached Meta's pairing screen and stayed up (seen).
- The set-up `/data` is not opened, renamed or written.
- **Rollback: flash image 31.** It works from fastboot even if the new boot loops or has no adb. The old `/data` comes back as it was.

Resetting the flags in the existing data was the other option. It was followed by a reboot loop on image 30 whose cause was never named, and its rollback needs working adb. Not recommended.

## Remote wipe

- The Lineage recovery in both boot images kept on the PC lists only `tmpfs` as `/data`, not userdata (read). So a wipe that reboots slot b into recovery should erase nothing stored (inferred).
- The key-destroy step acts on Lineage's own `/data`, which has no encryption keys (inferred).
- **Check before any sign-in:** that the boot partition actually on slot b has the same recovery list (step 4 below). If it lists userdata, stop: a wipe would take stock's data too.
- If the headset ever lands in recovery unasked, do not switch to slot a until Lineage recovery has been left. The wipe order is stored where both slots read it (inferred).
- A registration is per headset serial and stays after rollback. A wipe requested later on that account would also apply to stock slot a when it is online. Slot a already has that exposure if it is signed in.

## Other risks

| Risk | What we do |
|---|---|
| Setup downloads an OS update, which would write the other slot (stock) | `update_engine` is disabled in the image (read). Also set `persist.ovr.disable_nuxota=1`, Meta's own debug switch, before giving it Wi-Fi. This is the one step that differs from a normal headset |
| Boot loop | Flash image 31. The new `/data` keeps the previous boot's log (`diag20.prev`) to read later |
| Signing in turns adb off (the account's developer block) | adb on this image is started by our own script, so it should stay (inferred). Rollback needs only fastboot |
| Stock setup wants the phone app | Not known: the setup app's screens were not read |

## Steps (the owner runs every command)

Read-only checks on image 31, before anything is built or flashed. Every block starts in the platform-tools folder.

1. `.\adb shell getprop ro.boot.slot_suffix` gives `_b`.
2. `.\adb shell 'su -c "df -h /mnt/lineage-userdata"'` shows at least 12 GB free.
3. `.\adb shell 'su -c "ls -l /mnt/lineage-userdata/lineage"'` shows `data.img`.
4. Copy the boot partition out for reading: `.\adb shell 'su -c "dd if=/dev/block/bootdevice/by-name/boot_b of=/data/local/tmp/bootb.img"'`, then `.\adb pull /data/local/tmp/bootb.img`.
5. `.\adb shell getprop init.svc.update_engine` is not `running`.

Then, each on its own go:

6. Build image 32 on the PC, `e2fsck -fn` clean, and show the one-file difference from 31.
7. `.\adb reboot bootloader` (reboots), flash `system_b`, `.\fastboot reboot`.
8. With the headset still off Wi-Fi: check `/data` came from `data-setup.img`, set `persist.ovr.disable_nuxota 1`.
9. Put the headset on and go through setup: pairing, health and safety, Wi-Fi. **Stop at sign-in**, take one log bundle, report.
10. Sign in only after step 4 has passed and the account is chosen.
11. Roll back any time: flash image 31.

## The build

Image 32 was built and checked; its exact contents, the stock comparison and the anti-brick analysis are in [IMAGE-32.md](IMAGE-32.md).

## Pass

Meta's setup starts by itself, each screen advances, Guardian setup appears without any flag set by hand, sign-in completes, and the headset stays up for 10 minutes after a reboot.
