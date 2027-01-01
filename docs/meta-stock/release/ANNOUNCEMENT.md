<!-- DRAFT. Not announced anywhere. Before posting: add the download link and full checksums,
and confirm the files listed under "Get it" are the ones uploaded. -->

# 🎉🥽 The original Quest now runs Meta's VR on LineageOS! 🚀

✨ Your 2019 Quest (`monterey`) can now boot **LineageOS 17.1** with Meta's own v50 VR stack on top:
VrShell, SystemUX, tracking and Guardian. It comes as a **prebuilt image**, so there's nothing to
compile. 🙌 It lives in slot b and your stock system stays in slot a. Use it as a base and build on it! 🛠️

🧪 This is a **developer preview**. **Sign-in doesn't work properly yet and the app library stays
empty.** Everything below was seen on one headset.

## ✅ What works

| Seen on image 31 | Note |
|---|---|
| 🏠 Boot to Meta's VR Home | |
| 🎮 Head tracking and both controllers | |
| ⌨️ Shell bar, Meta's keyboard, passthrough | |
| 🛡️ Guardian setup | Tested with setup skipped, which needs one extra flag (see the findings doc) |
| 📶 Wi-Fi, sound after sleep, sleep and power menu | |
| 📸 Screenshots | Relies on a debug property the image sets |
| 🕹️ Apps and games | From earlier bring-up tests |
| 🆕 Meta's real first-time setup on a blank `/data` | Runs through like a normal headset |

## ⚠️ Known limitations (please read!)

- **OPEN: device certificate.** `OVRTZ sign failed status -25` from the headset's secure storage. Making
  `/persist` writable did not fix it.
- **OPEN: sign-in.** The connection to `graph.oculus.com` fails certificate pinning before login, so no
  access token is fetched. The app is checking Meta's short internal pin list, not its production list.
  What switches it to that list has not been found.
- The empty app library is probably caused by these two (inferred).
- Casting shows a black screen without a signed-in account. With an account it is untested.
- **This image is not secured.** It has a debug root helper with a public key, adb without
  authorization, and SELinux permissive. Anyone who can reach it over USB or your network can likely
  take control of it. Use it only on a network you trust, and keep nothing private on it.
- It is not byte-for-byte stock. It is a Lineage base carrying Meta's files, with Meta's platform apps
  re-signed with the public AOSP test key.
- Update protection is only partly proven. `update_engine` is disabled in the image. You must also set
  `persist.ovr.disable_nuxota` yourself. A 24 hour signed-in test has not been done.
- The account-side remote wipe service is Meta's, unchanged. Think about that before signing in.
- Audio beyond playback after sleep, Bluetooth, battery behaviour and long sessions are not assessed.

## 🔒 Privacy and fixes are separate and opt-in

The image carries Meta's stock telemetry as shipped. The
[privacy-block modules](https://github.com/Bubbagum88/quest1-DECOMP/tree/main/research/privacy/modules)
and [QuestEnhancer](https://github.com/Bubbagum88/QuestEnhancer) fixes are separate projects and are not
baked in. They are built for Magisk, this image has no Magisk, and none has been tested on it.

## 📦 Get it

**Download:** link to be added. **SHA-256:** to be added.

- `meta-stock-31-system.img`
- `lineage-boot.img`
- `lineage-make-data.sh`

## ⚡ Flash it

You need an unlocked bootloader, stock firmware in slot a, **root on stock** (for step 1) and a PC with
platform-tools. Back up `persist` first and read [the safety rules](../../../vr-build/SAFETY.md). Put the
three files in your platform-tools folder.

**1. Make LineageOS's storage** (on stock, needs about 12 GB free). Without this, nothing you do in
LineageOS survives a reboot.

```
cd C:\platform-tools
.\adb push lineage-make-data.sh /data/local/tmp/
.\adb shell "su -c 'sh /data/local/tmp/lineage-make-data.sh'"
```

**2. Flash slot b** (reboots the headset).

```
cd C:\platform-tools
.\adb reboot bootloader
.\fastboot flash boot_b lineage-boot.img
.\fastboot flash system_b meta-stock-31-system.img
.\fastboot set_active b
.\fastboot reboot
```

**3. Before you give it Wi-Fi:**

```
cd C:\platform-tools
.\adb shell "su -c 'setprop persist.ovr.disable_nuxota 1'"
```

**↩️ Back to stock** (reboots):

```
cd C:\platform-tools
.\adb reboot bootloader
.\fastboot set_active a
.\fastboot reboot
```

🚫 Never run `fastboot oem lock`, never flash XBL or ABL, and never choose factory reset in recovery,
because both slots share `userdata`.

## 📚 More

🔍 [What went wrong and how we found it](STRUGGLES.md), with log lines.

💙 Built on [literallycat's monterey device tree](https://github.com/literallycat/lineage_device_oculus_monterey).
