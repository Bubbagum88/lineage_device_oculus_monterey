#!/bin/bash
# Flash boot + system to the INACTIVE slot only. Read SAFETY.md first.
# Usage: flash-slot.sh SERIAL BOOT_IMG SYSTEM_IMG PERSIST_BACKUP_FILE
# The headset must be in fastboot (hold power + volume down, or `adb reboot bootloader`).
set -eu
[ "$#" -eq 4 ] || { sed -n '2,5p' "$0"; exit 2; }
SERIAL=$1; BOOT=$2; SYSTEM=$3; PERSIST=$4
for f in "$BOOT" "$SYSTEM" "$PERSIST"; do [ -s "$f" ] || { echo "missing or empty: $f"; exit 1; }; done
fb() { fastboot -s "$SERIAL" "$@"; }
ACTIVE=$(fb getvar current-slot 2>&1 | sed -n 's/^current-slot: *//p' | head -1)
case "$ACTIVE" in a) TARGET=b;; b) TARGET=a;; *) echo "cannot read current-slot (got '$ACTIVE'); stopping"; exit 1;; esac
echo "Stock/active slot: $ACTIVE.  This script will write slot $TARGET (boot_$TARGET, system_$TARGET)."
echo "It will NOT lock the bootloader, touch XBL/ABL, persist or userdata."
echo "Roll back later: fastboot set_active $ACTIVE, then fastboot reboot."
printf 'Type the headset serial %s to continue: ' "$SERIAL"
read -r typed; [ "$typed" = "$SERIAL" ] || { echo "no match, nothing written"; exit 1; }
fb flash "boot_$TARGET" "$BOOT"
fb flash "system_$TARGET" "$SYSTEM"
fb set_active "$TARGET"
echo "Written. Run fastboot -s $SERIAL reboot when you are ready."
