<!-- DRAFT. Not announced anywhere. Before posting: add the download link and full checksums,
confirm the files listed under "Links" are the ones uploaded, and turn on Issues for the repo. -->

# 🚀🎉 META'S VR ON LINEAGEOS FOR THE ORIGINAL QUEST IS HERE!!! 🥽🔥

The 2019 Quest (`monterey`) now boots **LineageOS 17.1** with Meta's own v50 VR stack on top, as a
**prebuilt image** you can flash. 🙌 It lives in slot b, your stock system stays in slot a, and it's
yours to build on. 🛠️

🧪 It's a **developer preview**: **sign-in doesn't work properly yet and the app library stays empty.**

## ✨ Key features

Seen on one headset, image 31:

- 🏠 **Meta's VR Home** with head tracking and **both controllers**
- 🆕 **Meta's real first-time setup** on a blank `/data`, like a normal headset
- ⌨️ Shell bar, Meta's keyboard and **passthrough**
- 🛡️ Guardian setup (tested with setup skipped, which needs [one extra flag](STRUGGLES.md))
- 📶 Wi-Fi, sound after sleep, sleep and power menu, screenshots
- 🕹️ Apps and games (from earlier bring-up tests)

## 🔗 Links

- 📦 **Download:** link to be added (`meta-stock-31-system.img`, `lineage-boot.img`,
  `lineage-make-data.sh`). **SHA-256:** to be added.
- 💻 **Source:** https://github.com/Bubbagum88/lineage_device_oculus_monterey
- 🔍 **The story, errors and log lines:** [what went wrong and how we found it](STRUGGLES.md)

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

## ⚡ Flash it

You need an unlocked bootloader, stock firmware in slot a, **root on stock** (for step 1) and a PC with
platform-tools. Back up `persist` first and read [the safety rules](../../../vr-build/SAFETY.md). Put the
three downloaded files in your platform-tools folder.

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

## 🐛 Expect issues, and please report them!

Open an issue at https://github.com/Bubbagum88/lineage_device_oculus_monterey/issues with what you did,
what you saw and your headset's logs. This collects them:

```
cd C:\platform-tools
.\adb shell "su -c meta20-bundle"
.\adb pull /sdcard/diag20.tar
```

👀 Logs can hold your serial number, Wi-Fi name and IP address. Check them before posting them in public.

## 🤝 Come help!

There's plenty to do, starting with sign-in. Testers with other headsets, fixes and pull requests are all
welcome, with or without an AI helper. 🤖

💙 Thanks to [literallycat](https://github.com/literallycat/lineage_device_oculus_monterey) for the
monterey device tree this is built on, and to everyone who has helped along the way. This is just the
beginning! 🌅
