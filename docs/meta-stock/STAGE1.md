# Stage 1: framework-only image ("meta-stock-1")

Diff of the stock file list against the live Lineage slot-b listing (test 38 + hand changes),
2026-12-16, by path only. Stock 4415 files, Lineage 3980; 2864 paths shared, 1551 stock-only,
1116 Lineage-only. Contents of files were NOT compared (the stock list has no hashes).

Files: `stage1-framework-replace.txt` (same path in both: take stock's), `stage1-framework-add.txt`
(stock-only: com.oculus.os.platform, oculus-system-services, their boot/odex files),
`stage1-framework-lineage-only.txt` (org.lineageos.platform + res, left alone or dropped?),
`stage1-etc-add.txt` (Meta permission/sysconfig xml), `stock-only-system-files.txt` (all 644
non-vndk/apex/vendor stock-only paths: Meta apps, daemons, libs, rc files; later stages).

## Open points (not verified)
- BOOTCLASSPATH / SYSTEMSERVERCLASSPATH come from init environment (not read yet). Stock's
  must include com.oculus.os.platform; Lineage's lists org.lineageos.platform. Check both
  `init.environ.rc` files before building.
- Lineage SystemUI/Settings/Trebuchet are built against Lineage's framework; on Meta's they may
  crash. Stage 1 success is only "system_server up, boot_completed, no Meta apps".
- debugfs writes carry no SELinux xattrs; the image runs permissive per the bring-up notes.
- Script: `tools/meta-stock/make-meta-stock-1.sh` (draft, untested; works on a copy of the base).

## Stages
1. framework only (this); 2. native daemons + libs + rc (tracking stack already present, keep);
3. VrDriver + VrShell + SystemUX + Guardian + OCMS/Horizon; 4. remove Monado/Betta/ovrstub.

## Classpath (read from /init.environ.rc at the image root, 2026-12-16, by the bring-up thread)
Stock BOOTCLASSPATH = runtime jars : F/com.oculus.os.platform.jar : F/framework.jar : F/ext.jar :
telephony-common : voip-common : ims-common : android.test.base : conscrypt : updatable-media.
Test38 = same minus com.oculus.os.platform.jar.
Stock SYSTEMSERVERCLASSPATH = F/oculus-system-services.jar : services.jar : ethernet-service.jar :
wifi-service.jar : com.android.location.provider.jar.
Test38 = F/org.lineageos.platform.jar : services.jar : ethernet-service : wifi-service : location.provider.
(F = /system/framework. DEX2OATBOOTCLASSPATH = BOOTCLASSPATH minus the two apex jars at the end.)

Stage 1 edit: in test38's /init.environ.rc set BOOTCLASSPATH and SYSTEMSERVERCLASSPATH (and the
DEX2OAT variant) to stock's lines. org.lineageos.platform.jar stays on disk but leaves
SYSTEMSERVERCLASSPATH, so Lineage's own services are not loaded against Meta's framework;
Lineage apps that need them may crash (accepted by isaac, 2026-12-15).
Write method: debugfs (the PC "VM" used for tests 3-38 per the bring-up handoff). The PC has no
WSL or debugfs; the ext4 reader used for read-only listing cannot write.
