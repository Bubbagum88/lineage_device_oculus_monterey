<!-- DRAFT. Companion to ANNOUNCEMENT.md, for readers who want the detail. -->

# What went wrong, and how we found it

Marks: **seen** (on the headset), **logs** (read in a log pull), **read** (image contents or decompiled
code), **inferred** (reasoning, not proven). One headset throughout. Log lines are quoted as recorded in
our notes; serials, addresses and tokens are left out.

## 1. Getting Meta's stack to boot at all

Each boot got one step further. The full table is in [BOOTLOG.md](../BOOTLOG.md), the causes in
[FINDINGS.md](../FINDINGS.md).

| Failure (logs) | Cause | Fix |
|---|---|---|
| zygote: ``Check failed: expext_static == ret->IsStatic()`` | Meta's boot image on Lineage's ART jars (inferred) | Meta's runtime APEX |
| zygote never starts, 479 linker errors | Meta patches native libraries | Take stock's 685 differing libs, keep `libselinux` |
| ``Signature mismatch for shared user android.uid.system`` | Two signing keys in one shared user | Re-sign Meta's platform apps with the AOSP test key |
| adb `unauthorized` | Stock `prop.default` copied over (`ro.adb.secure=1`) | Remove it |
| ``NoClassDefFoundError: android.os.UserManagerInternal`` | Lineage apps on Meta's framework | Use Meta's app set |
| ``Rebooting, reason: Checkpoint commit failed`` | Lineage's `vold` | Stock `vold` and `vdc` |
| ``PreferencesService: ... denied due to lack of permission``, then reboot | `settingsserver` starts before the app-info service and never registers again | Bring-up restart of `settingsserver`; later images boot without needing it (inferred from their flags) |

Two more lessons from later images: creating a short `/system/etc/prop.default` makes Android 10 ignore
`/default.prop`, and the image then hangs on the boot animation (seen). Lineage's `wpa_supplicant` lacks
a Meta interface, so Wi-Fi retried several times a second until the stock Wi-Fi files went in (logs).

## 2. Guardian would not start (solved)

With setup skipped by hand, pressing the Guardian tile did nothing. The service accepted the start and
the flags changed to `STATIONARY_START`, then no setup state machine ever ran. Logs repeated:

```
surface 0 does not exist in map
```

Turning on `persist.oculus.log_guardian_flows` showed other state machines logging and never the setup
one. The answer was in the decompiled service
([quest1-DECOMP PR 156](https://github.com/Bubbagum88/quest1-DECOMP/pull/156)): setup starts only if
the preference `first_time_nux_allow_guardian` is true. It defaults to false, and it does nothing and
logs nothing otherwise. Our skip set the "complete" flags, including Meta's back-fill flag, so Meta
never filled it in.

```
.\adb shell "su -c 'oculuspreferences --setc first_time_nux_allow_guardian true'"
```

Seen: Guardian setup worked at once. This only matters if you skip setup. The key goes before the value
in `--setc`, or it fails with `has wrong type`.

## 3. Bringing back Meta's real first-time setup

The skip was not in the image. It was stored in slot b's `/data`, which is one file,
`lineage/data.img`, on the shared `userdata` partition. Flashing the system image cannot remove it.

- First wipe attempt did nothing. The helper script refuses to overwrite:
  ```
  /data/lineage/data.img already exists, not touching it
  ```
  After booting, `first_time_nux_complete` still read `true` and the old databases were there (seen).
- What worked: from stock slot a, where the file is not mounted, delete it, then create and format a new
  8 GB one.
- Then `first_time_nux_complete` read `false`, and Meta's own setup ran to the end (seen).

Do not use recovery's factory reset for this. It erases `userdata`, including stock's data.

## 4. Keeping Meta from breaking the install

| Measure | Where | How sure |
|---|---|---|
| `update_engine` disabled, so nothing starts an OTA write | In the image | read |
| `persist.ovr.disable_nuxota=1`, Meta's own switch to skip the update step in setup | Set by hand, before Wi-Fi | read in the decompile |
| Recovery in slot b mounts `/data` as tmpfs only, so a wipe that reaches it should not erase shared storage | Read from `boot_b` | read, effect inferred |

NuxOta stays installed because it runs the real setup. An earlier image removed it to stop a reboot loop
(``Initiating delayed reboot due to prefstore failure``); once it was signed to match the other apps it
went back in. Not yet done: 24 hours online and signed in with no update or reboot.

## 5. Sign-in and the empty app library (OPEN)

Setup runs, but the library and store tiles stay empty.

**Wall A, device certificate.**

```
OVRTZ sign failed status -25
```

The signing runs in a TrustZone app, `ovrtz`, which keeps its key in secure storage. Our image mounts
`/persist` read-only to protect factory calibration, so that was the first suspect. It was wrong, or at
least not the whole story: after remounting read-write the line still appeared 48 times in the next log
(logs). The secure-storage daemons were all running.

**Wall B, certificate pinning.**

```
SSLPeerUnverifiedException: Certificate pinning failure!
```

19 times in that log, on `graph.oculus.com`, before any login. The server presented an ordinary public
certificate for `CN=*.oculus.com`, `O=Meta Platforms, Inc.`, chaining to DigiCert Global Root G2, so
this is not something intercepting the connection (logs).

Our first reading was that v50's pins had gone stale. **That was wrong.** The app carries two pin lists
(read in the decompile):

| List | Entries | Has DigiCert Global Root G2 |
|---|---|---|
| `FB_CERT_SHA256_PINS` (production) | 17 | Yes |
| `FB_INTERNAL_CERT_SHA256_PINS` (internal) | 2 | No |

The two fingerprints the log shows being demanded (`7AhOJILp…`, `9mgSamFI…`) are the internal pair
(read). So the app on this image is checking the internal list. We infer that the production list would
accept the same certificate. What selects the internal list is not yet known, and nothing has been
changed or tested.

## 6. Casting

Without an account the TV accepts the connection, then the headset logs:

```
Context::Get: Called before context was initialized
No packagename set
```

No encoder ever starts, so the TV is black and silent. Meta's platform layer needs stored credentials
and a logged-in user. We did not fake either. Detail: [CASTING-LIMITATION.md](../CASTING-LIMITATION.md).

## 7. Traps that cost us time

- PowerShell's `>` saves logcat as UTF-16, so a plain `grep` finds nothing.
- `logcat -c` followed at once by a dump gives an empty log. Use the headset first, then dump.
- We once called the `/persist` change a fix because the error seemed to stop. The next log showed it
  had not.
- We first blamed the pinning failure on old pins. The second pin list showed otherwise.
