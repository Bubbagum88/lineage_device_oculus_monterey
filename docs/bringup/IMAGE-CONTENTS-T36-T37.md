# Bring-up image contents, tests 35 to 37

Binaries are NOT committed here (Monado is ~100 MB, Betta's bring-up APK is
signed with its public debug key). Only the small config files are in
`rootdir/bringup/`; the binaries are listed with hashes so the build can pull
them from their own repos' CI.

| Test | Change |
| ---- | ------ |
| 35 | `trackingservice.rc` + `track_wait.sh` (in `rootdir/bringup/`): trackingservice starts only after the `HMDCalibration` binder service is registered. Test 34 started it too early and controllers were missing until a manual start. |
| 36 | Monado out-of-process runtime in /system (below). |
| 37 | Betta 0.38 priv-app (below). |

## Monado (test 36), all root:root 0644, label u:object_r:system_file:s0, dirs 0755
- /system/priv-app/Monado/Monado.apk  sha256 cf84339db6f24a8e771a6b1102e543af9d66b25452b5aed521dcc35426623b1d
  (source: Bubbagum88/monado-quest1, `-Pquest1`)
- /system/priv-app/Monado/lib/arm64/{libmonado-service.so, libzxingcpp_android.so, libopenxr_monado.so}
- /system/lib64/libopenxr_monado.so  sha256 e687750815e21d443ddb685ebb9b993cb98da5993e1dc61177493b082fcba58c
- /system/etc/openxr/1/active_runtime.json  (`rootdir/bringup/monado/`)
- /system/etc/permissions/privapp-permissions-monado.xml  (`rootdir/bringup/monado/`)

## Betta (test 37), same modes
- /system/priv-app/Betta/Betta.apk (betta-quest `lineage` branch, run 291, commit 0c9cc86; DEBUG key, bring-up only, never in a shared image)
- /system/etc/permissions/privapp-permissions-betta.xml  (`rootdir/bringup/betta/`)
Not the default home; Trebuchet stays.

Untested on a headset: everything in tests 36 and 37.
