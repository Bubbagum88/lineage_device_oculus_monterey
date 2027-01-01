# Image 32: real-setup test build, and what is honestly in it

Built 2026-12-31 from image 31 (sha256 starts `2fc4340e`) on the maintainer's PC. Marks: **read** (image contents compared with debugfs/e2fsck), **inferred**, **guess**. `e2fsck -fn` clean.

## Changes from image 31 (the whole list, read)

| File | Change | Why |
|---|---|---|
| `/system/bin/lineage-ramdata.sh` | `/data` now comes from `lineage/data-setup.img`, created empty (8 GB ext4) on first boot. The set-up `data.img` is never opened | Real first boot without touching the existing setup |
| `/system/etc/init/meta-prefs-kick.rc` | removed | Its script holds the old settings-heal and NUX-skip blocks. They were already off by flags; now the script cannot run at all |
| `/system/etc/init/meta19-wifi.rc` | removed | Wi-Fi seeding from a file. Setup should join Wi-Fi on Meta's own keyboard |
| `/system/etc/init/meta20-diag.rc` | selftest start removed (diag logging stays) | The selftest acted once per boot (MTP activity start/force-stop), which perturbs a real setup run |
| `/system/etc/init/meta-bringup.rc` | `persist.oculus.disableProtected=1` no longer set | Debug aid for screenshots, not stock. Cost: screenshots will be 0 bytes again |

## What image 32 is, honestly

It is **not** byte-for-byte stock, and cannot be: this line has always been a Lineage 17.1 base carrying Meta's stock VR stack. A full file compare of image 32 against the stock v50 dump (`stock-system-copy.img`) gives, out of 3,921 shared files: 3,320 byte-identical, 48 identical but re-signed (same contents by entry CRC and size, AOSP test key instead of Meta's platform key, because our build cannot sign with Meta's key), 553 differing (the Lineage base: init files, framework, APEX libraries built from AOSP source rather than Meta's copies). 771 files exist only in our image (Lineage framework plus our bring-up files), 541 only in stock (Lineage drops them, e.g. VNDK libs it does not ship).

**Meta's VR stack itself is stock**: every Meta VR app, daemon and library that the image carries is the tester's own stock file, unmodified or re-signed only. No telemetry block, no preference patch, no disabled Meta package is in the image. An honest consequence: **this image carries Meta's stock telemetry exactly as shipped.** Turning any of it off is a separate, opt-in step on a person's own device (the privacy-block modules), never baked in here.

Still in the image and **not** stock (read; each is listed in the workaround inventory): the bring-up scaffolding — `betta_rootd` root helper with its public debug key, `lineage-diag` adb bring-up, `meta20-diag`/`meta18-diag` logging, the `meta20-guard` fw_init timeout net, SELinux permissive, test-key signing. A build handed to anyone else must first drop the root helper and debug pieces (the release checklist's item 22); image 32 is a test build for this headset.

## "Meta must not be able to break it" (the owner's requirement)

Checked in the image (read), to verify on the headset (the test):

1. **OTA cannot flash over the system.** `update_engine` is `disabled` in its rc, so init never starts it. If anything started it anyway, an A/B payload writes the *inactive* slot and first verifies the source partitions' hashes, which no longer match stock, so it aborts rather than writes (inferred from update_engine's design; not tested). Watch for: any `update_engine` start line in the logs.
2. **NuxOta's update step.** NuxOta must stay installed, because it runs the real first-time flow, but its OS-update branch talks to Meta. Meta's own debug property `persist.ovr.disable_nuxota=1` makes it log "NuxOta is disabled, skipping update" and skip the update and high-priority-app checks while the NUX itself proceeds (read in the decomp). Set it live before giving the headset Wi-Fi; decide later whether a release bakes it in.
3. **The known loop.** NuxOta reboot loops happened when its preference reads raced our settings restart (image 13) or hit a half-written flag state (image 30). Image 32 has no settings restart and a genuinely empty preference store, the same state as image 11, which ran NuxOta and Meta's setup with no loop (read from the image-11 logs). If it loops anyway: flash 31, nothing lost.
4. **Store and app installs** are wanted and stay untouched.
5. **Remote wipe / account levers.** Out of scope of the image: the companion server is stock here, as on any headset. The recovery on slot b formats no shared storage (verified from the pulled `boot_b`: its fstab lists `/data` as tmpfs only). What a signed-in account exposes, and any protection a person applies, is that person's own choice on their own device, documented separately — not baked into this build.

## Rollback

Flash image 31 (`meta-stock-31-system.img`, sha256 starts `2fc4340e`). The set-up `/data` file was never opened, so everything returns as it was. If setup was completed on 32 and is wanted again later, the `data-setup.img` file keeps it.
