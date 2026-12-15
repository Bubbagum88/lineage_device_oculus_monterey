# LineageOS for the Oculus Quest 1 (monterey)

An attempt to run LineageOS on the original Oculus Quest (2019, codename
`monterey`, Snapdragon 835 / msm8998). This repository is the Android device
tree: the build configuration that tells LineageOS how to build for this
headset.

> **Status: experimental, boots, VR running in a first form.** LineageOS 17.1
> boots on slot b of a Quest 1 to the UI with GPU, a persistent `/data`, a stereo
> boot animation and fan control. Meta's tracking service runs on it: head and both
> Touch controllers are tracked (controllers need a manual service restart; cold-boot
> start is not solved). An open-source OpenXR runtime (Monado) draws: Betta Home
> renders upright at about 72 Hz in the lenses with controllers and pointer lasers
> shown, though some frames slip (seen on the headset 2026-12-15). The working image
> is still the built Lineage image patched with `debugfs` (`tools/bringup/`), not built end
> to end from this tree. All of this was seen on one headset by the maintainers; none
> of it is a release. Start with [docs/DEV-PREVIEW.md](docs/DEV-PREVIEW.md), then [vr-build/](vr-build/).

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
| Wi-Fi, audio, Bluetooth | Untested here |
| /data | A file-backed ext4 image on the shared userdata partition (persists across reboots; stock data is untouched). RAM fallback if it is missing |
| Meta libutils/liblog | Meta's display blobs need Meta's `libutils`/`liblog` (StaticString16, `__android_log_buf_assert`). The test images used Meta's copies; a source fix (libutils patch) is still to do |
| SELinux | No policy yet; permissive for bring-up (userdebug builds only) |
| Head and controller tracking | Via Meta's tracking service plus our stand-ins (`tools/ovrstub`, `q1posed` in the Monado fork): head valid on every cold boot; head and both controllers tracked in Betta Home. Controllers need a manual service restart after a cold boot (unsolved) |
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
