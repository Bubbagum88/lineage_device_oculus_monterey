# VR sensor survey, LineageOS 17.1 on Quest 1 (2026-12-15)

Read-only, over adb as the shell user (no su on this build). Device clock reads 11-20.

## What works
- **SyncBoss is alive and streaming.** Kernel driver `oculus_syncboss` on spi12.0 woke the MCU, entered the 1 kHz SPI loop, 697k transfers, 0 errors, 0 bad checksums (6-*.txt). `/dev/syncboss0`, `_control0`, `_stream0`, `_powerstate0` exist. Prox calibration loaded. `num_cameras=4`.
- **Meta's sensors HAL runs**: `vendor.oculus.hardware.sensors@1.0-service` (pid 767) registers IImu, IMag, IControllerProvider, ICameraProvider, IPowerstate, plus android.hardware.sensors@2.0. Also running: `sensors@1.0-iad` (IIad), `catty@1.0` (SyncBoss firmware log, SyncBossFW PERF lines every 60 s), `devicecert`, `usb@1.2-service.ovr`.
- **Camera kernel side is there**: /dev/video3-6 are `msm-sensor` (4 sensors registered), csiphy/csid/ispif/vfe/cpp subdevs, /dev/media0-4.

## What doesn't (yet)
- **Nobody consumes the data.** dmesg at 6 s: `miscfifo syncboss_stream0 opened by ...sensors@1.0-service (767) is full`. No trackingservice / vrruntime is present, so IMU, controller and camera streams have no client.
- Android sensor list has only "Syncboss Double Tap Virtual Sensor" (expected: Meta exposes IMU through its own HAL, not Android sensors).
- cameraserver: 0 Android cameras (expected: tracking cameras go through Oculus ICameraProvider, not android.hardware.camera.provider).
- Controllers: no pairing or controller lines in logcat.
- `E telemetry: Invalid telemetry handle` from the sensors HAL every minute; `vendor.oculus.hardware.telemetry@1.0::IDeviceTelemetry` is not in any manifest. Harmless so far.
- **health HAL crash loop** (`init.svc.vendor.health-hal-2-0=restarting`): abort `Assertion failed: deviceTelemetryClient_.get() == nullptr` in libhealthbattery.so `DockTelemetryReporter::reportDockTelemetry`. Same missing telemetry HAL. Not VR, but should be fixed (battery stats).
- **SELinux**: Oculus HALs run in `u:r:init:s0` and syncboss nodes are labeled plain `device`; everything works only because the build is permissive. Needs file_contexts + domains before enforcing.

## Files
1-device-nodes.txt, 2-services-props.txt, 3-sensorservice.txt, 4a-logcat-vr.txt, 4b-logcat-crash.txt, 4c-dmesg.txt, 5-hal-camera-controllers.txt, 6-syncboss-stats-camera-probe.txt
