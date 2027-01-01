# Release checklist: Meta stock VR on Lineage (script-only release)

One test per item. A release needs every line PASS on a clean flash of the final image, on a headset that has the tester's own stock v50 files. Record evidence as **seen** (headset), **logs**, or **guess**. No Meta binaries, accounts, tokens, serials, Wi-Fi names or IP addresses go into any log or bundle that is shared.

| # | Item | Test (one per line) | Pass when |
|---|---|---|---|
| 1 | Build from the tree | Run the build script on a clean machine from this repo plus the tester's own stock files | Image is produced; `e2fsck -fn` clean |
| 2 | Flash and slot | Flash to the inactive slot, `fastboot set_active`, read `ro.boot.slot_suffix` | Slot b boots; slot a untouched |
| 3 | Cold boot x5 | Power off and on five times | Reaches Meta's VR Home each time, no reboot for 10 min |
| 4 | Head tracking | `getheadtrackingdata` after boot | `valid:true` on every boot |
| 5 | Controllers | Turn on both controllers (charged), cold boot, no manual step | `trackinginterface_cli ls` lists each powered controller |
| 6 | Keyboard | Open a text field in VR | Keyboard draws and types |
| 7 | Passthrough | Quick settings passthrough toggle | Camera view shows; no wrapper process |
| 8 | Wi-Fi | Join a network from VR settings | Connected; no `Failed to setup P2p iface` lines |
| 9 | Meta server reachability | TLS connect to Meta's host, no sign-in | HTTP status returned, certificate verify 0 |
| 10 | Load / stutter | 3 h idle then a VR app | Load average under 6; steady 72 fps in `VrApi` lines |
| 11 | Reboot watch | Selftest `reboot_watch` and `no_delayed_reboot` | Both PASS over 1 h |
| 12 | NUX / back-fill | Image with NuxOta registered; reset NUX flags | `first_time_nux_backfill_complete` set by NuxOta, VrShell leaves "Awaiting back-fill" |
| 13 | Guardian setup | Pick room-scale and stationary from the Guardian tile | Setup dialog draws; state leaves `NotInSetup` |
| 14 | Screenshot | Take a screenshot | PNG larger than 1 MB, valid |
| 15 | Power-off menu | Use it | Device shuts down |
| 16 | Account / registration | Only after the remote-wipe service has been read and the maintainer agrees | Sign-in works; no wipe request is acted on |
| 17 | Default apps, Store, casting | Unpatched stock behaviour | Each opens and works, or is listed as a known gap |
| 18 | Audio, Bluetooth, battery, sleep | Play sound; pair a device; charge; sleep and wake | Each works, or is listed as a known gap |
| 19 | Workarounds | Compare against the workarounds table in README | Every remaining one has a reason and a fix owed |
| 20 | Crash scan | Tombstones, ANR, `Fatal signal` in a full log pull | None new; known: `calibrationserver` abort from read-only `/persist` |
| 21 | Second headset | Repeat items 3 to 10 on another unit | Same results |
| 22 | Release contents | List the release files | Scripts and overlay only; no Meta binaries, keys or logos |
| 23 | Meta online cannot break it | Signed in and online for 24 h: watch `update_engine` starts, NuxOta update lines, unexpected reboots | `update_engine` never runs; NuxOta logs "skipping update" (or no update branch); no reboot, system partition hash unchanged after |
