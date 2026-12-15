# Test 22 (Lineage + Meta trackingservice): result

- Flashed system_b OK. Boot never finished: bootanim stays up, system_server restarts in a loop (~70 s; start_count reached 5) with Watchdog dumps.
- Cause: test22 put Meta's `/system/lib64/libosutils.so` over Lineage's (both it and `/system/bin/trackingservice` are dated 18:15).
  Meta's libosutils needs `_ZN7android20PermissionController16getPackageForPidEiRNS_8String16E`, which Lineage's libbinder doesn't export.
  Every binary that links libosutils now fails with CANNOT LINK:
  - /system/bin/trackingservice
  - /system/vendor/bin/board_init
  - health@2.0-service.monterey (that's the one blocking boot), light@2.0, thermal@2.0
  - vendor.oculus.hardware.sensors@1.0-service and sensors@1.0-iad, catty@1.0, devicecert@1.0
- trackingservice: init starts it every 5 s, the linker fails, and init sends signal 9. It never ran. There's also an SELinux "no domain transition" warning, but it's harmless in permissive.
- Because the sensors HAL never started, `service list` shows no oculus or tracking services, there are no SyncBoss or miscfifo lines, and /data/misc/tracking is empty. cameraserver gets killed and restarted every ~70 s (the camera-daemon cpuset is missing). There were no camera sensor lines.
- To recover, I flashed test21-system.img back to system_b. It boots in 20 s, focus is StatusBar, GLES is Adreno 540, and /data is still loop7 7.8G.

## Fix for test 23
Don't overwrite system libosutils. Put Meta's copy (and any other Meta-only libs) in a private dir such as /system/lib64/oculus/, and give trackingservice that path through a wrapper or LD_LIBRARY_PATH in its rc. Or try Lineage's libosutils first and see which symbols trackingservice actually needs.
