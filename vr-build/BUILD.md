# Building the Quest 1 LineageOS VR stack yourself

Status (2026-12-15): **work in progress, written from the repos and the bring-up notes, not yet
followed start to finish by a fresh machine.** Be clear about what is proven:

| Part | State |
|---|---|
| LineageOS 17.1 builds from the device tree | built 2026-11-20 (cloud build) |
| Boots on slot B, UI, Adreno 540 GLES | seen on a headset (tests 12 to 21) |
| Head tracking via Meta's tracking service + `q1posed` | seen on a headset |
| Controllers | work only after a manual service restart; cold boot unresolved |
| Monado `hello_xr` | reached FOCUSED; nothing visible drawn yet |
| The VR pieces below as part of `m bacon` | **not done**: the working image is the stock-built Lineage image patched with `debugfs` (`tools/bringup/make-test*`) |

Read [SAFETY.md](SAFETY.md) first. Versions are pinned in [pins.env](pins.env).

## 0. Host
Linux or WSL2 Ubuntu 20.04-era, 300 GB free, 16 GB RAM: `scripts/check-host.sh`.

## 1. Get the sources
```
mkdir lineage && cd lineage
repo init -u https://github.com/LineageOS/android.git -b lineage-17.1
mkdir -p .repo/local_manifests
cp PATH_TO_THIS_REPO/vr-build/manifests/monterey.xml .repo/local_manifests/
repo sync
```
`monado-quest1` is private today; if you cannot read it, ask the maintainer.

## 2. Meta blobs: from YOUR headset only
Meta's blobs are never in this repo. Extract from your own headset (stock slot running, adb on) or a dump of its system image:
```
cd device/oculus/monterey
./extract-files.sh            # pulls from the connected headset
```
`proprietary-files-meta-vr.txt` lists the VR stack (tracking service, sensors HAL, libs). It is a draft
and `extract-files.sh` does not read it yet; the bring-up copied those files with `make-test22/23.cmds`.
Never publish an image that contains them.

## 3. Build Lineage
```
source build/envsetup.sh
lunch lineage_monterey-userdebug
m bacon
```

## 4. VR pieces (built separately for now)
* Monado runtime: in `external/monado-quest1`, `ANDROID_HOME=SDK_PATH ./gradlew -Pquest1 :src:xrt:targets:openxr_android:assembleOutOfProcessDebug`
  (needs Android SDK platforms 34/35, build-tools 34.0.0, NDK as in pins.env). Pose daemon: `src/xrt/drivers/quest1/daemon/build.sh` (NDK r28c).
* Binder stand-ins: `vr-build/scripts/build-ovrstub.sh` (source: `tools/ovrstub`, MIT).
* Betta: CI artifact of the `lineage` branch (`docs/LINEAGE-IMAGE.md` in betta-quest) or build with gradle. CI builds are signed with the public debug key: **bring-up only**.
* Where each file goes on the headset (layout from the bring-up): see `docs/bringup/IMAGE-CONTENTS-T36-T37.md` and the Monado notes
  (`/system/priv-app/Monado/`, `/system/lib64/libopenxr.monado.so`, `/system/etc/public.libraries-monado.txt`,
  `/system/etc/openxr/1/active_runtime.json`).

## 5. Make an image and flash
Until the tree installs the VR pieces itself, patch the built `system.img` with the `tools/bringup/make-test*` recipes, then:
```
vr-build/scripts/flash-slot.sh SERIAL boot.img system.img persist-backup.img
```
Back up `persist` first ([docs/bringup/plans/first-boot-plan.md](../docs/bringup/plans/first-boot-plan.md) step 2). Roll back with
`vr-build/scripts/rollback.sh SERIAL STOCK_SLOT`.

## Known gaps (to close in later PRs)
LineageOS revision not pinned; VR files not installed by the build; no blob extractor for the VR set;
Betta release signing key; controller cold-boot start order.
