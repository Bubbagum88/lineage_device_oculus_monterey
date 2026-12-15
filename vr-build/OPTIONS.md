# Options per layer, and named build profiles

Companion to [ARCHITECTURE.md](ARCHITECTURE.md) (layers and contracts) and [RESOURCES.md](RESOURCES.md)
(outside projects, licences, credit). This page lists **every option we have looked at for each layer**,
how far it got, and then combines them into build profiles.

Status words: **running** = seen working on a Quest 1 (by us, or as reported by the project's own
authors where marked); **built** = compiled, not seen working; **researched** = read and written up,
nothing run; **idea** = inferred, not read or tried. "Read" means we read the source or docs; "inferred"
means we reasoned from it. No option here has been timed or benchmarked by us unless it says so.
Licence column: for projects without a licence file we use **facts only** (no code or files copied).

## L0/L1: kernel, OS base, vendor layer

| Option | Status | Licence | Notes |
|---|---|---|---|
| **LineageOS 17.1 (Android 10) + Meta's prebuilt 4.4.205 kernel + Meta vendor blobs** (this repo) | running: boots, UI, GLES (Adreno 540), fan, persistent /data | Lineage Apache-2.0, kernel GPL-2.0, blobs Meta (yours, never redistributed) | Matches the stock Android version, so Meta's HALs run unchanged. |
| Lineage 18.1 / 20 on the same kernel | researched: branches exist, never booted | same | Stock kernel has `CONFIG_BPF_SYSCALL` off (Android 13 needs BPF); blobs are VNDK 29 so shims needed. 20 is the ceiling for legacy system-as-root. |
| **mata (Essential PH-1) kernel 4.4.302 + Lineage 22.2 tree, with Meta's drivers patched in** | researched (read 2026-12-15) | GPL-2.0 / Apache-2.0 | Same SoC (msm8998), Android 15 backports on a 4.4 kernel, real vendor partition. Open: how far Meta's tree diverged from CAF, and Meta's patched display HAL (CAC/mura) is the high-risk piece. |
| Kernel built from source (reproducible) | running per openquest's README (their headset; we have not reproduced it) | GPL-2.0 | Removes the prebuilt kernel from the tree. |
| Stock-based ROM (repack Meta's system, route 1) | researched; not started | Meta's | VR works because Meta's framework is intact; not open. |
| Port Meta's framework patches to Lineage (route 2) | researched; **research only** | n/a | Months of work; open VR (route 3) replaces it. |
| SteamOS on the Meta kernel via `fastboot boot` + libhybris | running per Quest1-SteamOS's README | MIT (repo); kernel GPL-2.0 | A different OS, not Lineage; included as prior art. |
| Display HAL: Meta's patched `hwcomposer.msm8998` (CAC, mura) vs source-built qcom-caf | Meta's: running; source-built: researched | Meta's / Apache-2.0 | Source-built loses Meta's colour/aberration correction unless ported. |

## L2: tracking source (writes the pose contract, see ARCHITECTURE C3)

| Option | Status | Licence | Notes |
|---|---|---|---|
| **A. Meta's `trackingservice` + `ovrstub` + `libossdk`, read by `q1posed`** (today) | running: head pose valid; controllers pair and track after a manual service restart; cold-boot controller start unresolved | Meta's blobs (yours); ovrstub/q1posed ours | The only option with full 6DoF head + controllers working on Lineage today. |
| B. Same service on SteamOS ("Path M": binder stubs, `q1trackd`) | running per Quest1-SteamOS | MIT | Our ovrstub and C3 layout follow it. |
| C. Native 4-camera capture, then open VIO ("Path O") | partly: capture done, VIO not integrated (Quest1-SteamOS, read) | MIT | Camera format: 2 x 640x480 mono at 30 Hz, Fisheye62 calibration in Rift S JSON schema (read). |
| **D. Zero-Meta controller decode + camera capture + own VIO** (openquest) | running per its README: own SyncBoss controller decoding, own VIO 7.6 cm ATE in place and 11.7 cm over 60 m vs Meta's tracking (their figures, not reproduced; measure is against Meta's output, not ground truth) | **no licence: facts only** | Closest to "no Meta code". Lineage boot attempts there failed early; Monado not started. |
| E. **Basalt** VIO + Monado's constellation controller tracking | researched | BSD-3 (Basalt); Monado BSL-1.0 | Best result on headset data in the Monado SLAM dataset paper. Main risk: CPU cost on the Snapdragon 835 (inferred; not measured). Needs a recorded Q1 dataset to benchmark. |
| F. HybVIO | researched, ranked below Basalt | GPL-3.0 | Stereo only, mostly dormant. |
| G. OpenVINS | researched, ranked below Basalt | GPL-3.0 | The same paper dropped it on headset data (poor accuracy); openquest got usable numbers with it on Quest 1 data, so treat as unresolved. |
| H. SVO Pro | researched | GPL-3.0 | ROS1 + GTSAM, no headset evaluation found. |
| Monado upstream outside-in (constellation) / thaytan's inside-out fork | researched (read) | BSL-1.0 | Controllers 3DoF upstream for Rift S/WMR; LED constellation tracking and inside-out live out of tree. |
| **Hand tracking**: Quest 2 / v56 / v72 / v74 engines via `q1engines` stand-in `libtrackingengines` | running per the community authors' reports (not by us) | no licence given: facts only | Runs on top of option A (replaces Meta's engine library). Models are ported to the Quest 1 DSP; v72 uses big cores (battery cost). Not open source: Meta models. |
| Offload to aDSP (`libhexagon` FastRPC) | Meta's: running; open replacement: idea | Meta's | Every DSP kernel also has a CPU/NEON reference in Meta's binary (read), so a CPU-only open path is possible. |

## L3: OpenXR runtime and compositor

| Option | Status | Licence | Notes |
|---|---|---|---|
| **Monado out-of-process Android runtime + `quest1` driver, Vulkan compositor** | built; `hello_xr` reached FOCUSED on the headset, nothing visible drawn yet | BSL-1.0 | Our fork adds the driver (reads C3, Meta lens numbers) and Android fixes (see PR notes in monado-quest1). |
| New GLES compositor | idea, **dropped**: upstream's Vulkan compositor serves GLES clients through AHardwareBuffer import (read) | n/a | Revisit only if Vulkan proves too heavy. Vulkan on the headset's Adreno 540 passed a probe; `VK_EXT_debug_utils` must be left out. |
| Monado SteamOS patch with direct-scanout (MDP) compositor | running per Quest1-SteamOS | BSL-1.0 patch | Fights SurfaceFlinger on Android; not used on Lineage. |
| Meta's VrDriver / VrApi runtime | stock only | Meta's | Needs Meta framework patches. Store games use VrApi and **will not run** on Monado (inferred); a libvrapi shim would be new work. |
| Khronos OpenXR loader (system `active_runtime.json`) | running (loads our runtime) | Apache-2.0 | Only the system path works; no broker needed. |
| Display timing and lens | measured by openquest: panel 71.82 Hz; a converter from Meta's lens mesh to Monado exists there | facts only | We use 72 Hz and Meta's numbers in the driver; compare before trusting. |

## L4: shell and apps

| Option | Status | Licence | Notes |
|---|---|---|---|
| **Betta Home** (OpenXR app) + Betta flat screens, as the HOME app | built (CI); nothing run on a headset | GPL-3.0 | Needs only `XR_KHR_android_create_instance` and `XR_KHR_opengl_es_enable`; head-only pointer until the controller driver lands. |
| Stock Android launcher (Trebuchet) as flat fallback | running | Apache-2.0 | Betta falls back to flat if XR setup fails. |
| Meta VrShell/SystemUX | stock only | Meta's | Needs Meta framework; the Betta-on-stock path replaces it in a different branch. |
| Flat Android in a floating window (community sketch) | idea | n/a | Simplest first demo on Monado. |
| SteamVR on SteamOS | running per Quest1-SteamOS (about 40 fps, no audio at the time) | proprietary | Reference point only. |

## L5: themes and layouts

| Option | Status | Notes |
|---|---|---|
| Betta layouts as plug-in modules (Classic stack, tabs, bar, dashboard, groups) with style separate from layout | researched (design note, quest1-DECOMP `research/shell/ui-layouts-survey.md`); not verified as implemented | A layout is an arrangement inside Betta's own window; on Lineage Betta owns the whole shell, so more is possible (inferred). |

## Cross-cutting: root and settings

| Option | Status | Notes |
|---|---|---|
| `betta_rootd` + forwarding `su`, pinned to Betta's signing cert, off by default, switch in Settings | built; not seen end to end | Lineage 17.1 has no `su` add-on. The release signing key is not set; builds pin the public debug cert (bring-up only). |
| Magisk-style root | researched | Alternative; changes the SELinux story. |
| Kernel fan floor | researched (kernel resets PWM every second; a user setting needs a kernel change) | |
| Debloat (Dialer, Messaging, Contacts, Calendar, Email); keep Meta accounts/social/store out | planned | One change at a time. |

## Build profiles

Each profile picks one option per layer. "Blobs" means files extracted from **your own** headset.

| | **P1 Meta-blobs today** | **P2 + hands** | **P3 Basalt head, Meta for the rest** | **P4 Zero-Meta** | **P5 Newer Android** |
|---|---|---|---|---|---|
| L0/L1 | Lineage 17.1, Meta kernel | same | same | Lineage 17.1, kernel built from source | mata kernel + Meta drivers, Lineage 20-22 |
| Display HAL | Meta's | Meta's | Meta's | open HWC or ported CAC (open work) | Meta's if it loads, else port |
| L2 head | Meta trackingservice (A) | A | Basalt (E) | own VIO (D) or Basalt (E) | A at first |
| L2 controllers | Meta service (A) | A | Meta service (A) | own decode (D) + Monado driver | A |
| L2 hands | none | q1engines stand-in | none | none | none |
| L3 | Monado Vulkan + quest1 driver | same | same | same | same |
| L4 / L5 | Betta Home | Betta Home | Betta Home | Betta Home | Betta Home |
| **Status** | the only one with working pieces on a headset; Monado frame and controllers pending | adds a Meta-model engine: not open | researched: needs a Q1 dataset and a CPU budget check | pieces exist separately in openquest and Monado; nothing integrated; GPU, Wi-Fi and modem still need Qualcomm/Meta blobs (inferred: "zero Meta code" is not "zero blobs") | researched only; two high-risk gates (Meta's HWC and `libossdk` on a newer SurfaceFlinger) |
| **Blocks next** | Monado drawing a frame; controller cold-boot order; controller slots in C3 | P1 first | benchmark | openquest has no licence: facts only, we would write our own | measure Meta kernel divergence |

Reference profile **P0 "SteamOS"**: Quest1-SteamOS as published (not Lineage). Not ours; listed so people know it exists.

Suggested order of work: finish P1 (frame, controllers in C3), then benchmark E on a recorded dataset
(P3), then decide whether P4 is reachable from E plus a controller decoder written from the openquest
facts.
