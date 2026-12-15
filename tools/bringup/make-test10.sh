#!/bin/sh
# Test 10 = test 9 + the remaining stock vendor files our image lacks (rfs modem links,
# audio/keymaster support libs, feature permission xmls, wlan_mac link), copied with
# stock mode/owner/label; diag links /mnt/vendor/persist -> /persist for tftp_server.
# Commands in test10-debugfs-cmds.txt (generated from the stock image). Run from ports\lineageos.
set -e
debugfs -w -f test3/test10-debugfs-cmds.txt "$1"
e2fsck -fn "$1"
