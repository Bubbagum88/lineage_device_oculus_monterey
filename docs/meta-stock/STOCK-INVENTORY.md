# Stock Meta files relevant to the stock-VR branch (step 1, partial)

Source: file list of the stock system image (firmware 49845030443200410, Android 10),
`files.txt`, read 2026-12-16. File NAMES only; no Meta files are in this repo.
Not done yet: a diff against the Lineage 17.1 image (the test38/test21 image listing is
not available to this session), and nothing was read inside the jars.

## Framework (stock `/system/framework`, sizes in bytes)
| File | Size | Note |
|---|---|---|
| framework.jar | 24,771,458 | Meta's build (2 com.oculus refs found earlier) |
| framework-res.apk | 13,065,982 | |
| services.jar | 11,169,052 | patched: 51 com.oculus refs |
| oculus-system-services.jar | 4,512,071 | Meta's 31 extra services |
| com.oculus.os.platform.jar + -res.apk | 1,021,110 | on BOOTCLASSPATH |
| wifi-service.jar | 5,635,805 | |
Boot image files `boot-com.oculus.os.platform.{art,oat,vdex}` sit next to the AOSP ones
in `framework/arm` and `framework/arm64`.

Consequence (inferred from file layout, not tested): the boot image (`boot*.art/oat`) is
compiled against Meta's `framework.jar`. Swapping in Meta's framework jars means taking
the matching boot images too, and Lineage's own apps (SystemUI, Settings, Trebuchet) and
lineage-sdk then run on a framework they were not built for. A real risk that route A
degrades into "the stock ROM with a Lineage kernel".

## Native libs (system)
Meta's own: `libosutils.so` (system lib/lib64 and vendor lib/lib64), `libossdk.oculus.so`,
`libvrapi.so`, `libopenxr_forwardloader.oculus.so`, `libripcclient.oculus.so`,
`libvrfocus_interface-cpp.so`, `libvrsensors-{hidlwrapper,utils}.so`, `libtrackingengines.so`,
`libtrackinginjection-service.so`, `libtrackingutils.so`, `libvrui_jni.so`,
`libOVRMrcLib.oculus.so`, `libxrstreaminghost.oculus.so`, `vendor.oculus.hardware.*@1.x.so`
(clocks, composer 1.0/1.1, sensors, sensors_java, telemetry).
Meta-patched AOSP libs (same names as AOSP): `libandroid_runtime.so` (+`_lazy`), `libaudioflinger.so`, `libgui.so`.

## Permissions / sysconfig (system/etc)
permissions: com.oculus.os.platform.xml, oculus.hardware.standalone_vr.xml, oculus.software.{anti_piracy,guardian,handtracking,license_management,mic_sharing,overlay_keyboard,store_app.signature.esig,unofficial_apps,wifi.sleep,xrsp}.xml, oculus_line_frequency_detection.xml, privapp-permissions-oculus.xml.
sysconfig: oculus-{backup-transport,bugreport-package-whitelist,doze-allowlist,hiddenapi-package-whitelist}.xml.

## Apps
priv-app: VrDriver, VrShell, SystemUX, Guardian, OCMS, VrAlertService, VrLockscreen, VrUsbApp, OculusGeocoder, com.oculus.yadi.YADI.
app: Horizon, VrHome, VrCastService, GuardianResources, OculusXrCvpPlugin.

## Init rc (system/etc/init, Meta)
calibrationserver, cameramuxmodeservice, cdxserver, gatekeeperservice, gpuprofilingservice, mrsystemservice, oculus.perfetto, oculus_shutdown_stats, ovr_crashreporter, ovr_crashuploader, perfstream, preferencesserver, runtimeipcbroker, telemetry, trackingservice, vrapiserver, vrfocusserver, vr_bootanim, wifitelemetry, xrspd.
