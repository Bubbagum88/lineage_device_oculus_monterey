# Lineage 17.1 on Quest 1 with Meta's stock VR stack

Branch `meta-stock-vr`. Requested by a community member (UZI) and chosen by the
maintainer 2026-12-16: LineageOS 17.1 running Meta's own VR software (VrDriver,
VrShell, SystemUX, Guardian) instead of Monado + Betta. The Monado/Betta work
stays on its own branches and is not touched here.

Status: PLAN ONLY. Nothing here has been built or flashed. Every claim about
Meta's framework is read from the stock image and decompiles (see quest1-DECOMP
`research/meta-os/`), not tried on a headset.

## Rules
- Meta files ship only inside images, never in this repo.
- Slot B only. Never slot A, XBL/ABL, persist, or `fastboot oem lock`.
- Warn the maintainer before any flash or reboot. Read logs before proposing fixes.
- Batch changes; test live before asking for a flash.

## Route A (chosen): carry Meta's framework pieces into the Lineage image
Order matters; each step is one image, logs read before the next.

1. **Inventory.** Diff stock `/system/framework`, `/system/lib64` and `/system/etc`
   against the Lineage 17.1 image. Output: exact list of Meta-added or
   Meta-modified files (jars, native libs, permissions xml, init rc).
2. **Framework.** `com.oculus.os.platform` on BOOTCLASSPATH, `oculus-system-services.jar`
   (31 services), Meta `services.jar`/`framework.jar` changes, and patched
   `libandroid_runtime` / `libaudioflinger` + `libosutils`. Boot classpath first;
   success = system_server up, boot_completed.
3. **Runtime.** VrDriver APK + libs, `vrapiserver`, `runtimeipcbroker`,
   `preferencesserver`, rc files, SELinux domains, `com.oculus.permission.*`.
   Remove the ovrstub stand-in (real services replace it).
4. **Shell.** VrShell, SystemUX, Guardian, VrAlertService, lockscreen.
   Accountless: many feature flags are off (QuestEnhancer used to force them).
5. Off the image: Monado, Betta home alias, ovrstub.

Draft blob list: `proprietary-files-meta-vr.txt`.

## Risks
- Same wall as the 2026-12-14 Monado decision: expect many system_server crash rounds.
- A Meta framework file may pull in more Meta files (native libs, SELinux, VINTF).
- Fallback: Route B (re-create patches from the `services.jar` decompile) is much slower;
  the stock-image repack route is the lower-risk alternative.
