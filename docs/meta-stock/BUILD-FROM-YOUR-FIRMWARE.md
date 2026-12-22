# Build from your own firmware

**Status: the steps below are what the maintainers did by hand. A single script that does all of it is not finished, so nothing here is yet a reproducible build.** The aim of the release is a script that takes *your own* stock firmware and produces the image, so no Meta file is ever in this repository or in a release.

## Inputs

1. Your own stock system dump (the `system_a` partition of your headset, firmware v50), taken from your own device. Never share it.
2. The LineageOS 17.1 `monterey` system image built from this device tree (`vr-build/BUILD.md`).
3. This repository's overlay: init files, flags, scripts, and the file lists under `docs/meta-stock/` (`stage1-*`, `stage2-*`, `stock-only-system-files.txt`).
4. The public AOSP test signing key (`platform.pk8` / `platform.x509.pem`, from the AOSP source tree) to re-sign Meta's platform APKs.

## Steps (manual today)

1. Copy the Lineage system image; work on a copy.
2. Take stock's framework, libraries, apex runtime, daemons and priv-apps per the lists in `docs/meta-stock/` (stages 1 to 4).
3. Re-sign every Meta platform APK with the AOSP test key, so shared-uid system apps match the platform (an app left on Meta's own key is skipped by the package manager; that is why NuxOta is missing on images before 30). Remove its odex/vdex.
4. Remove Lineage components that conflict (Lineage SystemUI, overlays, extras; see `vanilla-audit` notes).
5. Apply the image edits (flags, init, diag scripts, stock Wi-Fi file set).
6. Run `e2fsck -fy` then `e2fsck -fn`; record the image's own checksums in a file you keep.
7. Flash to the inactive slot with the package's flash script and verify with the selftest.

## Outputs and hashes

Record the SHA-256 of each input you used and of the final image, and put them in your report (not the files). Two people with the same firmware should get the same image hashes once the script exists; until then, hashes differ.

## What is missing

The ordered script, a test that re-runs it from scratch, and a check that no Meta file is committed (`tools/` has no guard yet).
