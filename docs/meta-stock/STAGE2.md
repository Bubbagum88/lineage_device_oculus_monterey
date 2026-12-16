# Stage 2 ("meta-stock-2"): take Meta's whole Android core (chosen by isaac 2026-12-16)

Why: meta-stock-1 (framework jars only) aborted zygote 23x in Lineage's libart
(`Check failed: expext_static == ret->IsStatic()` in InitStringInit while loading stock's boot
image). Read from logs `meta1-logcat.txt`; cause inferred: stock boot image vs Lineage's ART/core jars.

Take from stock, on top of meta-stock-1 (copy of test38 + stage 1):
- `stage2-apex-runtime-take-stock.txt`: all of /system/apex/com.android.runtime.release (ART, core
  jars, bionic in the apex). `stage2-apex-runtime-lineage-only-remove.txt`: Lineage-only files in
  that dir, removed so the dir is stock's.
- `stage2-libs-take-stock.txt`: Meta-patched libs (libandroid_runtime(+lazy), libaudioflinger,
  libgui, libosutils; audiopolicy libs only if present in both) plus every stock-only lib/lib64
  (Meta's own, inert until their daemons start).
Not in stage 2: Meta daemons, rc files, apps (stages 3-4), vndk-29 dirs (named in stock only: check).
Keep symlinks as symlinks (bring-up thread's script handles stock mode/type per file).
Expected next failures: health HAL telemetry assert (known), Lineage-only libs vs Meta's ART,
SELinux labels. Read logs before stage 3.
