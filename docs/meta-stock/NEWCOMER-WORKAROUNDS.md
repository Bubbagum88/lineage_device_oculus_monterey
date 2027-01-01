# Workaround rows that suit newcomers

Easiest first (no kernel or decomp work needed):
1. **Lineage boot animation**: compare it with Meta's own and propose a position/size; one file, easy to test.
2. **Diag services**: confirm a release image without them still boots and passes the selftest.
3. **`device_provisioned` / NUX flags**: after image 30, test whether the stock first-boot flow runs without our flag writer.
4. **Screenshot property**: confirm `persist.oculus.disableProtected=1` is the only change needed, on your unit.

Harder (need a headset and logs): zygote 32/64 setup, health/charger HALs, SELinux enforcing, debug root.
