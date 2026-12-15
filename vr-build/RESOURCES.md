# Resources and credits

Everything outside this project that the VR stack leans on or learned from. Licences are as we
recorded them; **check the repository yourself before reusing anything**. Where a project has no
licence we used facts only and copied no code or files. Links marked (not re-checked) were taken from
our notes and not opened today.

## Operating system and kernel
| Project | Licence | What it gives us |
|---|---|---|
| [LineageOS](https://lineageos.org) (`LineageOS/android`, lineage-17.1) | Apache-2.0 | The OS base. |
| literallycat's `device_oculus_monterey` | see repo | The auto-generated Quest 1 device tree this repo was forked from. Thanks. |
| [facebookincubator/oculus-linux-kernel](https://github.com/facebookincubator/oculus-linux-kernel) | GPL-2.0 | Meta's published kernel source (SyncBoss, camera, panel drivers). |
| [LineageOS/android_device_essential_mata](https://github.com/LineageOS/android_device_essential_mata) and [android_kernel_essential_msm8998](https://github.com/LineageOS/android_kernel_essential_msm8998) | Apache-2.0 / GPL-2.0 | Same-SoC (msm8998) tree on Android 15 with a 4.4 kernel: the model for a newer base. Maintainers listed on the LineageOS wiki: haggertk, npjohnson, tomoms. |
| [sony-msm8998](https://github.com/sony-msm8998) (not re-checked) | per repo | More msm8998 reference trees. |
| [TheCez/device_oculus_monterey](https://github.com/TheCez/device_oculus_monterey) (not re-checked) | per repo | A TWRP/OrangeFox recovery that runs from RAM (`fastboot boot`) on the Quest 1. |

## Quest 1 research projects
| Project | Licence | What it gives us |
|---|---|---|
| [nicolas-riera/Quest1-SteamOS](https://github.com/nicolas-riera/Quest1-SteamOS) | MIT (repo); kernel GPL-2.0 | Proof the Meta tracking service runs outside Meta's OS with binder stubs; `ovrstub`, `q1trackd`, the pose shared-memory layout, 4-camera capture (`qcam`), lens numbers. Our `ovrstub` and C3 follow it. Credit: Nicalay2 / nicolas-riera. |
| [DIYTechnologist/openquest](https://github.com/DIYTechnologist/openquest) (work credited to ryanm101) | **none: facts only** | Zero-Meta SyncBoss controller decoding and camera capture, own VIO figures, display timing, a reproducible kernel build, and a hard lesson: `fastboot oem lock` bricks the headset. |
| Bluedragon, PrintlnFu4 and others on the Quest 1 modding Discord | no licence given: facts only | Hand tracking on the Quest 1 from Quest 2 engines (v56, v72, v74) and the `q1engines` stand-in library. No files from them are in this repo. |
| starseed and the `#lineage-os-port-q1` Discord channel | n/a | The community goal list that shapes this port. |

## OpenXR and tracking
| Project | Licence | What it gives us |
|---|---|---|
| [Monado](https://gitlab.freedesktop.org/monado/monado) | BSL-1.0 | The OpenXR runtime. |
| [thaytan's Monado fork](https://gitlab.freedesktop.org/thaytan/monado) | BSL-1.0 | Inside-out tracking work not in upstream (link checked; contents only read from notes). |
| [KhronosGroup/OpenXR-SDK-Source](https://github.com/KhronosGroup/OpenXR-SDK-Source) | Apache-2.0 (see repo) | The loader and `hello_xr`. |
| [Basalt](https://gitlab.com/VladyslavUsenko/basalt) (Vladyslav Usenko et al.) | BSD-3-Clause | Visual-inertial odometry; best of those compared on headset data. |
| [OpenVINS](https://github.com/rpng/open_vins) (RPNG, Univ. of Delaware) | GPL-3.0 | VIO; used in openquest's own tracking. |
| [HybVIO](https://github.com/SpectacularAI/HybVIO) (Spectacular AI) | GPL-3.0 | VIO comparison. |
| [SVO Pro](https://github.com/uzh-rpg/rpg_svo_pro_open) (UZH RPG) | GPL-3.0 | VIO comparison. |
| Monado SLAM Dataset paper, arXiv:2508.00088 (not re-checked; section IV) | paper | Headset-data comparison that ranked Basalt first and dropped OpenVINS and HybVIO. |
| Project Aria documentation (Meta) (not re-checked) | docs | Public description of the Fisheye62 camera model Meta's tracking uses. |

## This project's own repos
| Repo | Licence | Role |
|---|---|---|
| [Bubbagum88/lineage_device_oculus_monterey](https://github.com/Bubbagum88/lineage_device_oculus_monterey) | Apache-2.0 | This device tree and `vr-build/`. |
| [Bubbagum88/betta-quest](https://github.com/Bubbagum88/betta-quest) | GPL-3.0 | Betta shell. |
| [Bubbagum88/quest1-DECOMP](https://github.com/Bubbagum88/quest1-DECOMP) | see repo | Specs and notes on Meta's firmware; the research behind the tracking and display choices. |
| Bubbagum88/monado-quest1 | BSL-1.0 | Monado fork with the Quest 1 driver and pose daemon (private at time of writing). |

## What is deliberately not here
Meta's binaries, images, logos and sounds; anything extracted from a headset; serial numbers, IP
addresses, logs that show a room. You extract your own blobs from your own headset.
