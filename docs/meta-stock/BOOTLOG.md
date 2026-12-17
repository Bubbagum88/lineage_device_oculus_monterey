# Meta-stock boot log (one row per boot; slot b; logs on the maintainer's PC, meta<N>-*.txt)

| Boot | Image | Change | First failure (from logs) | Cause | Fix / next |
|---|---|---|---|---|---|
| 1 | meta-stock-1 | test38 + stock framework jars, com.oculus.os.platform, stock classpath in /init.environ.rc | zygote aborts 23x: `Check failed: expext_static == ret->IsStatic()` in `WellKnownClasses::InitStringInit` loading boot image | stock boot image vs Lineage's libart/core jars (inferred) | stage 2: take stock's runtime APEX |
| 2 | meta-stock-2 | + stock com.android.runtime.release apex, Meta-patched libs, stock-only libs | zygote never starts: 479 linker errors, 3 missing symbols (`PermissionController::getPackageForPid`, `SysMemInfo::ReadZoneWatermarks`, `AudioParameter::assistantPackageName`) | Meta-patched libbinder, libmeminfo, libmedia_helper, libaudiopolicymanager still Lineage's | stage 3: take stock's version of 685 differing libs (not libselinux) |
| 3 | meta-stock-3 | + 685 stock libs | system_server reaches PackageManagerService, dies: `Signature mismatch for shared user android.uid.system` on framework-res.apk and com.oculus.os.platform-res.apk. Side: wificond aborts 7x in stock libbinder (ubsan implicit-conversion) | Meta's framework APKs signed with Meta key (E8:F0:EB:38...), Lineage system-uid apps with AOSP test key (C8:A2:E9:BC...) | stage 4: re-sign those two APKs with the AOSP test platform key |

Evidence level: all rows are read from logs of boots 1 to 3 on the headset. Causes marked inferred are not proven.
