# LineageOS for the Oculus Quest 1 (monterey)

An attempt to run LineageOS on the original Oculus Quest (2019, codename
`monterey`, Snapdragon 835 / msm8998). This repository is the Android device
tree: the build configuration that tells LineageOS how to build for this
headset.

> **Status: experimental, not a release.** This branch (`meta-stock-vr`) runs
> **Meta's own stock VR stack** (VrShell, SystemUX, tracking service, Guardian) on
> LineageOS 17.1 in slot b of a Quest 1. It is a hand-patched image, not built end to
> end from this tree, and every result below comes from one headset. Each item says
> how well it is known: **seen** (the maintainer saw it on the headset), **logs**
> (measured in a log pull), or **guess** (not verified). Image numbers are
> `meta-stock-N`; the newest flashed image is 28. Details: [docs/meta-stock/](docs/meta-stock/PLAN.md).
> A separate track runs the open-source Monado runtime and Betta Home instead of Meta's
> shell (see "Monado track" below); start with [docs/DEV-PREVIEW.md](docs/DEV-PREVIEW.md) and [vr-build/](vr-build/).

## Meta stock VR on Lineage: status on image 28

| Item | State | Evidence |
|---|---|---|
| Boot to Meta's VR Home on slot b | Works | seen |
| Head tracking | Works on cold boot | seen, logs |
| Controllers | Come up with Meta's stock start order and no restart (the old manual service restart is gone). A controller with a dead battery is simply not listed | seen |
| Keyboard | Meta's keyboard appears | seen |
| Passthrough (camera view) | Works through Meta's quick settings, no wrapper, no patch | seen |
| Wi-Fi, internet | Works. Reachability of Meta's server host over TLS checked (HTTP status only, no sign-in) | seen, logs |
| Wi-Fi P2P retry loop | Fixed on image 28 by swapping in the stock Wi-Fi file set (Lineage's `wpa_supplicant` lacked the vendor interface Meta's Wi-Fi service needs). Before the fix: wifi processes burned hundreds of CPU-minutes and the headset stuttered after many hours | logs |
| Load on a 3.5 h run | Load average about 4.6 (image 25 at 21 h: about 9.7). Long-hours stutter on 28 not retested | logs |
| Screenshots | Work with `persist.oculus.disableProtected=1` | seen, logs |
| `/data` | A file-backed ext4 image on the shared userdata partition (persists); an older note saying "RAM disk" is out of date | logs |
| Audio, Bluetooth (beyond adapter start), battery, sleep, thermal over time | Not assessed | none |
| Meta account sign-in, device registration, default app pulls, Store, casting | Not tested. Do not sign in with an account until the remote-wipe service has been read (a wipe request from the account might act on this slot; guess) | none |

### Open problems

- **Guardian setup never starts.** The tile click gives only a force-show; the state machine stays `NotInSetup` and the VrShell setup flag stays false. Decomp and probes are in [docs/meta-stock/](docs/meta-stock/) notes; cause not found.
- **First-time setup (NUX) back-fill never completes.** VrShell waits for `first_time_nux_backfill_complete`, which Meta's NuxOta app writes. NuxOta is not registered on 28 because it is still signed with Meta's platform key while the other system-uid apps are re-signed with the public AOSP test key (guess: pm rejects the shared-uid mismatch). Image 30 re-signs it; built, not flashed.
- **`calibrationserver` aborts** now and then: `/persist` is read-only here, so it cannot write online calibration. Effect on tracking accuracy unknown.
- **Sensor FIFO / SPI**: the syncboss SPI thread uses about a third of a core, with occasional "Bad magic" and FIFO-full messages (cause unknown).
- **Guardian reports `memoryPressure=Critical`** all the time (3.9 GB RAM, no swap use); harm unknown.
- **One headset only.** Nothing here is checked on a second unit.

### Workarounds still in the image (to be removed or proven needed)

| Workaround | Why it is there |
|---|---|
| Debug root (`betta_rootd`, adbd from a diag script) | adb root wedged adbd; real fix owed |
| SELinux permissive | No Meta-compatible policy yet |
| `zygote64_32` | Matches Meta's 32-bit VrShell |
| Health HAL, charger and USB HAL services disabled or stubbed | Not working on this base yet |
| Lineage boot animation (made closer together) | Meta's own boot animation service is replaced; decision by the maintainer |
| Diagnostic services (`meta20-diag`, selftest) | Test images only; a release drops them |

### Corrections to older text

Older versions of this README said there was no tracking, that controllers needed a
manual restart, and that Wi-Fi/audio/Bluetooth were unverified. Tracking and
controllers now work without a restart (above); audio and Bluetooth remain unassessed.

## Monado track

LineageOS 17.1
boots on slot b of a Quest 1 to the UI with GPU, a persistent `/data`, a stereo
boot animation and fan control. Meta's tracking service runs on it: head and both
Touch controllers are tracked (on these Monado-track images the controllers needed a manual service restart after a cold boot when last tested). An open-source OpenXR runtime (Monado) draws: Betta Home
renders upright at about 72 Hz in the lenses with controllers and pointer lasers
shown, though some frames slip (seen on the headset 2026-12-15). The working image
is still the built Lineage image patched with `debugfs` (`tools/bringup/`), not built end
to end from this tree. All of this was seen on one headset by the maintainers; none
of it is a release. Start with [docs/DEV-PREVIEW.md](docs/DEV-PREVIEW.md), then [vr-build/](vr-build/).

## Where to read next

| You want | Read |
|---|---|
| Build it yourself, step by step, with the safety rules | [vr-build/BUILD.md](vr-build/BUILD.md), [vr-build/SAFETY.md](vr-build/SAFETY.md) |
| How the VR stack is layered and how to swap a layer | [vr-build/ARCHITECTURE.md](vr-build/ARCHITECTURE.md) |
| Every option we researched per layer, and build profiles | [vr-build/OPTIONS.md](vr-build/OPTIONS.md) |
| Outside projects, licences and credit | [vr-build/RESOURCES.md](vr-build/RESOURCES.md) |
| How the bring-up went, test by test | [docs/bringup/](docs/bringup/README.md) |

## Branches

| Branch | LineageOS | Android | Notes |
|---|---|---|---|
| `main` | 17.1 | 10 | Same as `lineage-17.1`. Start here. |
| `lineage-17.1` | 17.1 | 10 | Matches the stock firmware's Android version, so Meta's blobs run unchanged. |
| `lineage-18.1` | 18.1 | 11 | Blobs are Android 10 (VNDK 29): some may need shims. |
| `lineage-20` | 20.0 | 13 | Needs the above, plus most likely a kernel with BPF enabled (Meta's has `CONFIG_BPF_SYSCALL` off). |

LineageOS 20 is the highest version this headset can reach without changing
how it boots: Android 14 dropped support for legacy system-as-root.

## What works

| Part | State |
|---|---|
| Build configuration | 17.1 builds (2026-11-20); the boot fixes of 2026-12-14 are in the tree but not built yet |
| Boot | Boots to the UI on slot b in about 36 s (patched bring-up image; five cold boots checked 2026-12-15) |
| Display, GPU | Work: Adreno 540 GLES 3.2, UI, stereo boot animation. The panel needs a 180 degree rotation (applied in the image) |
| Fan | Kernel-controlled, works (about 1950 rpm idle). A user setting needs a kernel change |
| adb | adbd listens on port 5555; connecting over Wi-Fi is untested |
| Wi-Fi, audio, Bluetooth | Wi-Fi works on the Meta stock images (see above); audio and Bluetooth untested |
| /data | A file-backed ext4 image on the shared userdata partition (persists across reboots; stock data is untouched). RAM fallback if it is missing |
| Meta libutils/liblog | Meta's display blobs need Meta's `libutils`/`liblog` (StaticString16, `__android_log_buf_assert`). The test images used Meta's copies; a source fix (libutils patch) is still to do |
| SELinux | No policy yet; permissive for bring-up (userdebug builds only) |
| Head and controller tracking | Via Meta's tracking service plus our stand-ins (`tools/ovrstub`, `q1posed` in the Monado fork): head valid on every cold boot; head and both controllers tracked in Betta Home. On the Monado track, controllers still needed a manual service restart after a cold boot when last tested; the Meta stock images no longer do |
| OpenXR (Monado), VR compositor | Betta Home renders upright at about 72 Hz with controllers and lasers drawn; some frames slip. Controller buttons, hand tracking and VR apps other than Betta Home are untested |

## Device facts

Measured on a Quest 1 running firmware `49845030443200410` (Android 10):

- A/B slots, legacy system-as-root, recovery-as-boot (same boot layout as the Pixel 2).
- No vendor partition: `/vendor` lives inside `/system`.
- Treble: `ro.treble.enabled=true`, `ro.vndk.version=29`.
- Partition sizes: `boot_a` 67108864 bytes, `system_a` 2684354560 bytes.
- Kernel: Meta's prebuilt Linux 4.4.205 (`prebuilts/kernel`, Image.gz with appended dtb).

## Building (lineage-17.1)

Needs a Linux PC (or WSL2) with about 300 GB free, 16 GB+ RAM, and an
Ubuntu 18.04/20.04-era toolchain. A first build takes several hours.

```
repo init -u https://github.com/LineageOS/android.git -b lineage-17.1
repo sync
git clone -b lineage-17.1 https://github.com/Bubbagum88/lineage_device_oculus_monterey device/oculus/monterey
cd device/oculus/monterey && ./extract-files.sh /path/to/stock/system/dump && cd ../../..
source build/envsetup.sh
lunch lineage_monterey-userdebug
m bacon
```

`extract-files.sh` copies Meta's vendor blobs from a dump of the stock system
(or from a connected headset over adb) into `vendor/oculus/monterey`. Those
blobs are Meta's and are never committed here.

## Safety

The Quest 1 is easy to brick. Read this before testing anything.

- **Never run `fastboot oem lock`.** It relocks the bootloader and can leave the
  headset unbootable with no way back.
- Back up `boot_a`, `boot_b`, `system_a`, `system_b` and `persist` before writing anything.
- `fastboot boot` runs a boot image from RAM without writing it, but because
  of legacy system-as-root the kernel still mounts the system partition, so it
  cannot test a new system on its own. Testing LineageOS means writing its system
  image to the **inactive** slot and switching with `fastboot set_active`.
- After a failed boot: `fastboot getvar slot-unbootable:a`, then
  `fastboot set_active a` to get back to the stock slot.
- There is no UART access on a stock headset, so early boot failures leave no log.

## Credits

Full list with licences: [vr-build/RESOURCES.md](vr-build/RESOURCES.md).

- **literallycat**: the original auto-generated device tree this is forked from.
- **The LineageOS Project** and the maintainers of the Essential PH-1 (`mata`) trees, our reference for a newer base on the same SoC.
- **Monado** (Collabora and contributors, BSL-1.0): the OpenXR runtime. Our fork adds a Quest 1 driver and Android fixes.
- **Khronos Group**: the OpenXR loader and `hello_xr`.
- **Quest1-SteamOS** (nicolas-riera, MIT): showed Meta's tracking service can run outside Meta's OS. Our `ovrstub` and the pose shared-memory layout follow its approach.
- **openquest** (DIYTechnologist, work credited to ryanm101; no licence, facts only): published Quest 1
  research (partition sizes, legacy system-as-root, zero-Meta controller decoding). No openquest code is included.
- **The Quest 1 modding community on Discord**, including the hand-tracking port authors and the
  `#lineage-os-port-q1` channel, and sheazywi, who found the GPU driver symlink problem.
- **Meta**: the kernel source is published at
  github.com/facebookincubator/oculus-linux-kernel. Meta's binaries are never included here.

Device tree files are Apache-2.0 (see the SPDX headers).
