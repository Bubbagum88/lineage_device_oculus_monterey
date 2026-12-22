# Contributing (meta-stock-vr)

This branch runs Meta's stock VR stack on LineageOS 17.1 on a Quest 1. It is experimental and one headset has tested it. Help with setup and testing is welcome. Read this first; the Quest 1 is easy to brick.

## Ground rules

- **Slot B only.** Lineage goes to the inactive slot. Never write XBL, ABL or `persist`. Never run `fastboot oem lock`.
- Know your way back: `fastboot set_active a` returns to the stock slot. `fastboot flash` does not switch slots; check `getprop ro.boot.slot_suffix` after boot.
- One change per test image, with the previous image ready as rollback.
- **Never publish Meta's files.** No Meta binaries, APKs, jars, libraries, logos or decompiled code in issues, PRs or releases. Names, counts, hashes and paths are fine.
- **Never publish secrets or personal data**: account tokens, Wi-Fi names or passwords, serial numbers, IP addresses, your name. Check every log bundle for them before sharing (search for `psk`, `token`, your serial, your SSID). Do not sign in to a Meta account on a test image yet (see issue draft `meta-server`).
- Doc and script changes go in small PRs. Do not claim something works without saying how you know.

## How to report

Say, for each item: the **image number** (`meta-stock-N`), and whether it was **seen** (you watched it on the headset), **measured** (in a log) or a **guess**. Include the one log bundle below, not piecemeal snippets.

## One log bundle after a test

Run your tests first, then collect once: `su -c meta20-bundle` packs the diagnostics, tombstones and crash log into `/sdcard/diag20.tar`; pull it with `adb pull`. Also pull the selftest results and one full `logcat -b all -d` and `dmesg` taken at the same time, using files on the device. Do not redirect adb output with PowerShell `>`. Details: [docs/meta-stock/TESTING.md](docs/meta-stock/TESTING.md). **Check the bundle for secrets before sharing it** (Wi-Fi settings, tokens, serial numbers, addresses).

## PowerShell style

Every command block starts with its `cd` line, uses `.\adb` and `.\fastboot`, has no `<placeholders>`, and puts no `$VARIABLE` inside a double-quoted `adb shell` string. Run one `su -c "..."` per root command. For fastboot flashing use `cmd /c "... > file 2>&1"`, not `Tee-Object`.

## Where to start

Open problems are drafted in [docs/meta-stock/issues/](docs/meta-stock/issues/). Workaround rows easiest for newcomers are listed in [docs/meta-stock/NEWCOMER-WORKAROUNDS.md](docs/meta-stock/NEWCOMER-WORKAROUNDS.md).
