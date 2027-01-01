# NuxOta is not registered (first-time setup back-fill never completes)

Labels: nux-ota
Title: Meta's NuxOta app is skipped by the package manager

## Evidence so far
- measured: with the NUX flags reset, VrShell logs "Awaiting System Settings back-fill for NUX flow" about every 10 ms and never continues.
- read (decomp): the wait ends when `first_time_nux_backfill_complete` is true; Meta's NuxOta service (`BackfillSettings.runBackfill`) writes it.
- measured: `pm list packages` has no `com.oculus.nux.ota`; the APK is in `priv-app` but still signed with Meta's platform key (other system-uid apps are re-signed with the public AOSP test key).
- earlier image (13): NuxOta caused "delayed reboot due to prefstore failure" about every 79 s.

## Unknown
Whether the signature mismatch is really why pm skips it (no PackageManager log line was captured); whether the reboot loop returns now.

## Test
Flash image 30 (NuxOta re-signed). Expect `pm list packages` to list it and a "Backfilling settings." log line; watch `no_delayed_reboot` and `reboot_watch`. Roll back to image 28 if it loops.
