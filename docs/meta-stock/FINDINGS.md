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
(Updated after meta-stock-12: wificond and gatekeeperd are now stock, update_engine is disabled and the Lineage-built apps in the list below are removed; checkpoint reboot fixed in section 6; the rest is still open.)
- AppOps `SecurityException: Specified package android under uid 1037 but it is really 1000`.
- wificond aborts in stock libbinder (ubsan implicit-conversion); update_engine SIGSEGV; "service 'idmap' died".
- Still Lineage-built in meta-stock-7: AudioFX, LineageParts, LineageSettingsProvider, LineageSetupWizard, Seedvault, Updater, DynamicSystemInstallation, ExtServices, CtsShim and several small apps.
- SELinux is permissive; many denials (kgsl-3d0, sync_fence) are not yet cleaned up.
- Not yet checked: VINTF, vendor permissions, signature checks in VrShell/SystemUX.

## 6b. Checkpoint reboot: fixed by stock vold and vdc
- meta-stock-9 replaced Lineage's /system/bin/vold and vdc with stock's (the image's libs they need are identical to stock). After that `vdc checkpoint supportsCheckpoint/commitChanges/needsCheckpoint` all exit 0 and the "Checkpoint commit failed" reboot is gone. The /metadata tmpfs and `persist.vold.dont_commit_checkpoint` were not enough on their own (boots 8 and 9).

## 9. Preferences service: startup race (meta-stock-9 to 12)
- Symptom: VrShell (and others) crash-loop with `SystemPreferences.cpp:524 ... PreferencesManager setListener ... returned status 8`; 229 to 790 `PreferencesService: ... denied due to lack of permission, check app key's permission field`; the system reboots about 25 s after the first crash.
- Not signing, not manifest: the OS permission check passes (`PermissionCache checking com.oculus.permission.READ_SETTINGS for uid=10137 => granted`; the permission is declared in com.oculus.os.platform-res as signature|preinstalled).
- Cause: the denial is the settingsserver's own table. App keys come from AppInfoRetriever (oculus-system-services.jar, published as `PreferencesAppInfoInquirer`): the settingsserver calls `registerPackageInfoListener`, then the retriever pushes every installed app's `oculus_preferences` JSON schema via `onSchema`. settingsserver starts in post-fs-data, before system_server, and does not re-register once the inquirer exists. Result: dumpsys shows `AppInfoService Connected: True, Listening: False`, system.db `packages` holds only the 10 native uid-1000 rows, and every app key is "unregistered".
- Proof: `stop settingsserver; start settingsserver` after the inquirer reports `PackageManager Ready: Y` gives `Listener Registered: Y`, `Handler Thread Ready: Y`, `Listening: True`, 0 denials, VrShell stays up (meta11). Thread dumps (kill -3 system_server, debuggerd -b settingsserver) showed no thread holding AppInfoRetriever's mLock, so it is not a deadlock.
- The `ServiceManager: add_service('PreferencesAppInfoInquirer') ... ALREADY REGISTERED, OVERRIDE` log line is benign: OculusWindowManager logs the same.
- Bring-up workaround (meta-stock-12): `meta-prefs-kick` service restarts settingsserver once the inquirer is ready. Proper fix options for later Lineage ports: start settingsserver after system_server publishes the inquirer, or make settingsserver retry registration.

## 10. Native daemons: what can be swapped for stock
- Safe: daemons whose every NEEDED lib is byte-identical to stock (wificond, gatekeeperd after stage 3). Not safe yet: netd, installd, keystore, servicemanager, hwservicemanager, because the image keeps Lineage's libselinux.so. Stock wificond fixes the ubsan crash loop seen with Lineage's wificond on Meta's libbinder.
- update_engine (Lineage's) segfaults in UpdateEngineDaemon::OnInit; disabled in meta-stock-10 (no OTA wanted).
