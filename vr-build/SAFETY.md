# Safety: read before you flash anything

The Quest 1 is easy to brick. These rules come from the bring-up and are not optional.

1. **Never run `fastboot oem lock`.** It relocks the bootloader and this build will not boot.
2. **Never flash XBL or ABL**, and never touch the stock slot. Write only the **inactive** slot
   (`boot_X` / `system_X`, where X is the slot that is NOT running Meta's OS).
3. **Never choose "Factory data reset"** in recovery. `userdata` is shared between slots; a reset
   wipes the stock data. If stock recovery says "Can't load Android system", choose **Try again**.
4. **Back up `persist`** (partition `private`, your headset's sensor calibration) before the first
   flash. It is unique to your unit. Never write to it.
5. **Rollback**: hold power + volume down for fastboot, then
   `fastboot set_active SLOT_OF_STOCK` and `fastboot reboot`.
6. One person flashes at a time. Reboot only when you mean to.
7. Meta binaries are **yours to extract from your own headset** and are never committed, uploaded or
   shared. Do not publish images built from them.
8. Do not share logs with your serial number, IP address, or camera/passthrough images of your room.

Unlock status, slot and firmware are checked by `scripts/flash-slot.sh`, which refuses to continue
unless the target slot is inactive.
