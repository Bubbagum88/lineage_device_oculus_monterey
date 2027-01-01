# Workarounds still in the image

Labels: workaround
Title: Remove or justify each workaround

Rows (each needs a real fix or a documented reason): debug root (`betta_rootd`, adbd from a diag script), SELinux permissive, `zygote64_32`, health/charger/USB HAL disabled or stubbed, Lineage boot animation, diag services, `device_provisioned`/NUX flag setting (SETUP_BLOCK), `persist.oculus.disableProtected` for screenshots.

Evidence: see the README table and `vanilla-audit` notes. Unknown: which rows are still needed once NuxOta is registered and the services start in stock order. Test: remove one row per image and run the selftest. Newcomer picks: [../NEWCOMER-WORKAROUNDS.md](../NEWCOMER-WORKAROUNDS.md).
