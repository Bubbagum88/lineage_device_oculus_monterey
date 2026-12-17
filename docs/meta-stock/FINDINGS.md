# Running Meta's stock VR stack on Lineage 17.1 (Quest 1): requirements found so far

Source: headset logs of meta-stock-1 to 6 (see BOOTLOG.md). Names and paths only; no Meta files are in this repo. Items marked GUESS are not proven.

## 1. Runtime and libraries
- Lineage's ART/core jars cannot load Meta's boot image: zygote aborts in `WellKnownClasses::InitStringInit`. Take Meta's `com.android.runtime.release` APEX with the stock framework (inferred cause, fixed by doing so).
- Meta patched several native libs that Meta's framework needs: libbinder, libmeminfo, libmedia_helper, libaudiopolicymanager (missing symbols: `PermissionController::getPackageForPid`, `SysMemInfo::ReadZoneWatermarks`, `AudioParameter::assistantPackageName`), also libandroid_runtime, libaudioflinger, libgui, libosutils. Taking stock's version of the 685 differing libs fixed all linker errors. Exception: keep Lineage's libselinux (Lineage's init needs it).
- Classpaths come from `/init.environ.rc`: BOOTCLASSPATH has `com.oculus.os.platform.jar` first after the runtime jars; SYSTEMSERVERCLASSPATH starts with `oculus-system-services.jar` (31 services), then Meta's patched `services.jar`.

## 2. Signatures
- Meta's platform key (E8:F0:EB:38..., "Oculus AOSP_Platform_Pub") differs from the AOSP test platform key Lineage uses (C8:A2:E9:BC...). Apps sharing `android.uid.system` must share one signer or PackageManager aborts (`Signature mismatch for shared user`).
- Fix used: re-sign framework-res, com.oculus.os.platform-res and every Meta system-uid app (44) with the AOSP test key via apksig. Signer check on meta-stock-7: 0 conflicts, 0 unsigned.

## 3. Privapp permissions
- Android 10 enforces the privapp-permissions whitelist. Stock's XMLs do not cover Lineage's apps and the reverse. With `ro.control_privapp_permissions=enforce` system_server aborts; `log` only logs. meta-stock-6 uses stock XMLs plus `log`.

## 4. adb and props
- Stock `/system/etc/prop.default` sets `ro.adb.secure=1`, `ro.debuggable=0`, `persist.sys.usb.config=none`. Copying it made adb `unauthorized`. Do not carry it over.

## 5. Build fingerprint
- AOSP shows "internal problem with your device" when `Build.isBuildConsistent()` fails. System fingerprint (from /system/build.prop) and vendor fingerprint (ro.vendor.build.fingerprint, ro.bootimage.build.fingerprint, also ro.system.build.fingerprint) must be equal. They were not.

## 6. Storage checkpoint and /metadata
- After boot completes, AMS calls `commitChanges()` when `supportsCheckpoint()` is true; failure reboots with `Checkpoint commit failed`. Observed. The cause is GUESS: vold logs `Could not stat /metadata` and writes `/metadata/vold/checkpoint`; our /data is a loop image on the shared userdata partition and there is no /metadata. meta-stock-7 adds a tmpfs /metadata with /metadata/vold.

## 7. SystemUI and Home
- Stock Meta has no `com.android.systemui`. Home is Meta's ShellEnv; Settings, Provision, ManagedProvisioning also declare HOME.
- Lineage's SystemUI on Meta's framework-res crashes: `OverviewProxyService` gets a null recents component (Meta's framework does not define it). Remove Lineage's SystemUI and Lineage-only apps (they were built against Lineage's framework and hit `NoClassDefFoundError: android.os.UserManagerInternal`).

## 8. Still open (seen, not fixed)
- AppOps `SecurityException: Specified package android under uid 1037 but it is really 1000`.
- wificond aborts in stock libbinder (ubsan implicit-conversion); update_engine SIGSEGV; "service 'idmap' died".
- Still Lineage-built in meta-stock-7: AudioFX, LineageParts, LineageSettingsProvider, LineageSetupWizard, Seedvault, Updater, DynamicSystemInstallation, ExtServices, CtsShim and several small apps.
- SELinux is permissive; many denials (kgsl-3d0, sync_fence) are not yet cleaned up.
- Not yet checked: VINTF, vendor permissions, signature checks in VrShell/SystemUX.
