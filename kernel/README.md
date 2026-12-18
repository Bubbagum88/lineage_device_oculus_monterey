# Quest 1 kernel patches

The device tree boots Meta's stock kernel binary (`prebuilts/kernel`, 4.4.205-perf+; see
`BoardConfig.mk` for why). This folder holds what is needed to build a replacement from Meta's
published GPL source (`facebookincubator/oculus-linux-kernel`, commit 6929f73) with fixes found by
the **Quest1-SteamOS** project (https://github.com/nicolas-riera/Quest1-SteamOS, MIT,
(c) 2026 Quest1-SteamOS contributors: nicolas-riera, sheazywi). The patches and `lse_emul.c` are
theirs, copied unchanged; the MIT notice is in `patches/LICENSE.Quest1-SteamOS`.
`stock-kernel.config` is the stock kernel's own config (their `recon/kernel.config`, read from a headset).

| Patch | What it does |
|---|---|
| `lse_emul.c`, `lse-fast-undef.patch` | Emulates ARMv8.1 LSE atomics (and LDAPR) for user space; the Kryo 280 is ARMv8.0, so binaries built for 8.1+ die with SIGILL (e.g. Portal SourceVR) |
| `fan-curve.patch`, `fan-standby.patch` | Fan ramps under each thermal zone's trip instead of jumping 120 to 255 at 85 C; stays off in sleep while cool. fan-standby applies after fan-curve |
| `codec-resume-sync.patch` | CM7104 codec loses its register cache in suspend; writes it back on resume |
| `ion-pool-cap.patch` | Caps the ION system heap's freed-page pools (they held hundreds of MB) |
| `mdss-pipe-owner.patch` | MDSS pipes pass between clients without a black frame (boot animation to Home) |

Not taken: their `quest1-kernel.patch` (syscall backports for systemd, `internal/` stand-ins),
`kgsl-lazy` (large, for their own driver stack), bt/loop/cgroup/devpts/cpuinfo patches (Linux userspace).

## Build
`tools/kernel/build-kernel.sh <workdir> <outdir>` gives `Image.gz-dtb`. A kernel built this way
lacks whatever Meta's unpublished `drivers/staging/oculus/internal/` holds, which is why the stock
binary stays the default. Quest1-SteamOS boots all its hardware without it, but nobody has booted
this on Lineage. Verified so far: all seven patched files compile (host gcc 13 with
`-fcommon`, not Android's gcc 4.9). Not verified: a full link, booting, any behaviour.
