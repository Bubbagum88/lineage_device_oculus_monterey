#!/bin/bash
# Checks the PC before a LineageOS 17.1 build. Changes nothing.
set -u
ok=1
need() { command -v "$1" >/dev/null 2>&1 || { echo "MISSING tool: $1"; ok=0; }; }
for t in git repo python3 make gcc java adb fastboot debugfs e2fsck; do need "$t"; done
free_gb=$(df -P --output=avail -BG . | tail -1 | tr -dc '0-9')
mem_gb=$(awk '/MemTotal/ {printf "%d", $2/1024/1024}' /proc/meminfo)
[ "${free_gb:-0}" -ge 300 ] || { echo "LOW disk: ${free_gb} GB free, 300 GB wanted"; ok=0; }
[ "${mem_gb:-0}" -ge 16 ] || { echo "LOW RAM: ${mem_gb} GB, 16 GB wanted"; ok=0; }
[ "$ok" = 1 ] && echo "host looks fine" || { echo "fix the above first"; exit 1; }
