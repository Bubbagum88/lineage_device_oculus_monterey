#!/bin/bash
# Switch back to stock. Usage: rollback.sh SERIAL STOCK_SLOT   (a or b)
set -eu
[ "$#" -eq 2 ] || { echo "usage: rollback.sh SERIAL STOCK_SLOT"; exit 2; }
case "$2" in a|b) ;; *) echo "STOCK_SLOT must be a or b"; exit 2;; esac
fastboot -s "$1" set_active "$2"
fastboot -s "$1" reboot
