# Layers of the Quest 1 VR stack, and how to swap one

Why this page exists: there will be several variations of VR, tracking and shell on top of the same
base. Each layer below talks to its neighbours only through a **contract** (a file, a path, a service
name or an API), so a layer can be replaced without editing the ones around it. Where that is not
true today, section 4 says so.

Status words follow the rest of this repo: **seen** = observed on a headset, **built** = compiled/CI
only, **plan** = not written. Facts were read from the repos on 2026-12-15 (device tree cf28fab,
monado-quest1 6397a109, betta-quest main/lineage); nothing here was run for this page.

See also [OPTIONS.md](OPTIONS.md) (every researched option per layer, and build profiles) and [RESOURCES.md](RESOURCES.md) (outside projects, licences, credit).

## 1. The layers, bottom to top

```
 L5  Themes / layouts          Betta (looks, dock/library layouts)
 L4  Shell + apps              Betta Home (OpenXR app) + Betta screens (plain Android)
 --- contract C4: OpenXR 1.0 loader + the runtime's extension list ----------------------
 L3  OpenXR runtime            Monado (out-of-process APK) + quest1 driver (lens, HMD properties)
 --- contract C3: pose shared memory (q1track_shm v1) + root-service commands -------------
 L2  Tracking source           q1posed daemon <- Meta trackingservice (via ovrstub + libossdk) [today]
 --- contract C2: vendor HAL / kernel interfaces (syncboss, camera, display) -------------
 L1  OS + vendor layer         LineageOS 17.1 + Meta's vendor HALs and libs (extracted by you)
 L0  Hardware + kernel         Quest 1, Meta's 4.4.205 kernel
 side: root service (betta_rootd + RootHelper) for settings that need root; contract C5
```

| Layer | Owns | Lives in |
|---|---|---|
| L0/L1 | boot, display, GPU, Wi-Fi, fan, HALs, SELinux, init rc files | this repo (device tree), your extracted blobs |
| L2 | turning sensors into poses and buttons | `monado-quest1` `src/xrt/drivers/quest1/daemon` (q1posed), `tools/ovrstub` here, Meta binaries (yours) |
| L3 | OpenXR API, compositing, lens correction, pose prediction | `monado-quest1` |
| L4 | Home room, panels, pointer, settings UI, launching apps | `betta-quest` |
| L5 | appearance and layout choices | `betta-quest` (not read for this page; see section 4, item 11) |

## 2. The contracts

**C2, vendor/kernel (L1 to L2).** Everything L2 reads: Meta's tracking service talking to the sensors
HAL over binder, `/dev/uinput` for buttons, SyncBoss and camera nodes. Specs: quest1-DECOMP
`research/meta-os/specs/syncboss-protocol.md`, `tracking-camera-capture.md`. Seen: head tracking and
controller poses work from Meta's service after calibrationserver starts (cold-boot start order still
open). This contract is Meta's, not ours; we only consume it.

**C3, pose shared memory (L2 to L3).** One writer, many readers. File `/dev/q1track/poses`
(override env `QUEST1_TRACK_SHM`), struct `q1track_shm`, magic `0x4b525431`, **version 1**, seqlock
(`seq` odd while writing), CLOCK_MONOTONIC nanoseconds, metres, +Y up, -Z forward, quaternion xyzw (OpenXR
convention). Contents: head pose, `ipd`, two controller slots (id, buttons, trigger, grip, stick, battery,
pose), haptic request fields from the client. Header: `src/xrt/drivers/quest1/quest1_track_shm.h`.
Seen: head pose flows through it. Not yet: controller slots are in the layout but nothing fills them.
The file must be world-readable (`chmod 755 /dev/q1track`, fixed in q1posed).

**C4, OpenXR (L3 to L4).** The Khronos loader (1.1.65 in Betta) finds the runtime from
`/system/etc/openxr/1/active_runtime.json`; the runtime library must be named `libopenxr.<name>.so` and
listed in `/system/etc/public.libraries-<name>.txt` or the app's linker namespace refuses it. Betta Home
needs: `XR_KHR_android_create_instance` and `XR_KHR_opengl_es_enable`; optional hand tracking; one
projection layer (2 GLES views) plus quad layers; STAGE then LOCAL space; one action set with a
`/user/hand/*` pose and booleans; `oculus/touch_controller` bindings with `khr/simple_controller` fallback;
focus events. Seen: hello_xr reached FOCUSED. Not seen: Home on Monado; no controller profile yet.

**C5, root service (L4 to L1).** Betta asks for root jobs through `betta_rootd` (abstract socket) and
`/system/bin/su` that only runs `RootHelper` from an APK with a pinned signing cert
(`/system/etc/betta_rootd.conf`). Commands today: fan RPM, pairing, backlight, LED, root-access flag.
Built; not seen working end to end.

**Display (L1 to L3).** The panel is 2880x1600 at 72 Hz and is mounted upside down. **SurfaceFlinger owns
the rotation**: `ro.surface_flinger.primary_display_orientation=ORIENTATION_180` in this tree's `vendor.prop`
(seen on the headset: the UI is upright with it, test 24). Everything that goes through SurfaceFlinger (Betta's flat
screens, any 2D app, a runtime that draws into a normal surface) is therefore already right and must not rotate
again. A compositor that writes panel pixels in the panel's own orientation has to undo that rotation exactly once,
and that compensation belongs in the headset-specific driver (`quest1_hmd`), not in the generic compositor or in
Betta. Monado drop 11 did this by flipping the picture (seen: it showed upright after). If the property is ever
removed or changed, the driver's compensation has to change with it; suggested follow-up for the Monado fork: read
the property instead of hard-coding the flip.

## 3. What it takes to swap a layer

**Other tracking source** (e.g. Basalt/inside-out in Monado's own stack, or a different daemon).
Write C3 version 1 (or bump the version and teach the quest1 driver both). The driver and Betta do not
change. If the new source needs no Meta service, `ovrstub`, calibrationserver and the Meta tracking libs
drop out of the image. Quest1-SteamOS's `q1trackd` already uses the same layout.

**Other OpenXR runtime** (a different Monado build, another runtime). Install its library as
`libopenxr.<name>.so`, add `public.libraries-<name>.txt`, point `active_runtime.json` at it. It must read C3
itself (or ship its own driver) and cover the C4 extension list above. Betta does not change. Cost: the
runtime files are baked into `/system` today (leak 7).

**Other headset.** New device tree (L0/L1). A new HMD driver in the runtime (lens model, FOV, panel size,
IPD source), which today is `quest1_hmd.c`. A tracking daemon that writes C3. Betta needs Quest 1
specific helper commands replaced or hidden (leak 6). C3 and C4 stay.

**Other shell.** Any OpenXR app can replace Betta Home as the Home app. It loses Betta's root jobs (C5)
unless it speaks to `betta_rootd` or the helper moves out of Betta (leak 6).

**Other OS base** (LineageOS 18/20). Device tree branches exist (`lineage-18.1`, `lineage-20`), the vendor
blobs are Android 10, so L1 needs shims. L2 to L4 are APKs and daemons and should carry over; untested.

**New theme or layout.** L5 only, assuming Betta keeps looks separate from logic (not verified, item 11).

## 4. Where layers leak into each other today

1. **L2 depends on Meta's stack by name.** q1posed reads `trackingservice` through Meta's libossdk, and
   `ovrstub` exists only to satisfy Meta's services. So "tracking source" is not swappable until that
   dependency is behind C3 only, and the image must carry Meta libs.
2. **Controllers bypass C3.** C3 has controller slots, but the plan for Betta's button popup is to run
   Meta's `trackinginterface_cli getcontrollerbuttondata` as root, and pairing runs Meta's `pairing_ctl`.
   Betta then depends on Meta's tracking tool, not on the contract. Fix: q1posed fills the controller
   slots; Betta reads C3 or an equivalent root-helper command that does not name Meta tools.
3. **Hard-coded path.** `/dev/q1track/poses` is baked into driver and daemon (env override exists).
   Permissions were wrong once because of init's umask; the daemon, not the runtime, must own the mode.
4. **Display orientation**: owner decided and now in the tree (SurfaceFlinger, see Display above). Remaining
   leak: the Monado driver's compensating flip is hard-coded, not tied to the property.
5. **Headset facts inside the runtime driver.** Lens numbers and panel geometry live in the quest1 driver
   and some come from Meta's stock calibration (`/persist`). Good for a per-headset layer, but there is
   no separate "headset description" file other drivers could share.
6. **Betta contains Quest 1 / Lineage specifics.** RootHelper commands (fan, LED, backlight, Meta pairing)
   are headset-specific and live in the shell app, and the stock flavor uses Meta's `oculuspreferences`
   for similar jobs. A "platform helper" interface in Betta would let another headset supply its own.
7. **Runtime packaging is part of the OS image.** The loader finds the runtime only in `/system`
   (`active_runtime.json`, `public.libraries-*.txt`, priv-app permission file); no installable-broker route was found
   working. This cannot move out of `/system`, but the registration files now come from this tree (`vr-runtime.mk`,
   opt-in `MONTEREY_VR_STACK=true`) instead of being patched into the image by hand. Still outside the tree: the
   Monado APK and `libopenxr.monado.so` (built in monado-quest1) and Betta's APK; swapping the runtime means
   changing those two files plus the library, not rebuilding Betta.
8. **Start-order coupling.** calibrationserver, then trackingservice, then q1posed, then Monado, then Betta.
   On a cold boot controllers come up "None connected" (seen, cause unknown; trk_watch restarts the service as a
   workaround). Layers used to have only C3's `update_ns` staleness to go on. Now `trk_watch` publishes
   `vendor.q1.tracking.state` (`waiting`, `restarting`, `ready`, `no_calibration`) and `vendor.q1.tracking.controllers`
   (how many controllers trackingservice lists). A layer waits on `ready` (init trigger
   `on property:vendor.q1.tracking.state=ready`, or `getprop`) instead of a timer. Not yet: C3 itself has no state
   field, so a tracking source other than Meta's has to set these properties itself (or C3 gets a field later), and the
   properties need SELinux property_contexts once the policy stops being permissive.
9. **Betta's requirements shaped the runtime.** GLES and quad layers became the compositor's MVP. That is
   a legitimate C4 requirement, but it should be a written list (section 2), not an assumption.
10. **No version negotiation.** C3 has `version` but readers have no fallback; C5 has none at all.
11. **L5 not checked.** I did not verify that Betta separates theme/layout data from logic. The project
    notes describe a layouts idea; confirm it exists in code before relying on L5 being swappable.

## 5. Suggested next steps (small, each its own PR)
* Document the C3 header as the spec of record and add a reader-side test (seqlock, staleness).
* Make q1posed fill the controller slots; move Betta's button popup to C3.
* Monado driver: derive the display flip from `ro.surface_flinger.primary_display_orientation` (leak 4).
* Betta: a platform-helper interface, with the Quest 1 / Lineage implementation behind it.
* Make Monado and Betta wait on `vendor.q1.tracking.state=ready` instead of timers; give C3 a state field so non-Meta sources can signal too.
