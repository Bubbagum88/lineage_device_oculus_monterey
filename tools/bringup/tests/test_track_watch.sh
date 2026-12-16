#!/bin/bash
# Host test for rootdir/bringup/track_watch.sh: runs it against fake `service`, `syncboss_input_tool`,
# `trackinginterface_cli`, `setprop`, `sleep`, `stop`, `start`, `logcat` and checks the published properties.
# Usage: tools/bringup/tests/test_track_watch.sh   (prints PASS/FAIL lines and RESULT)
set -u
here=$(cd "$(dirname "$0")" && pwd); script=$here/../../../rootdir/bringup/track_watch.sh
fail=0
check() { if [ "$2" = "$3" ]; then echo "PASS $1"; else echo "FAIL $1: got '$2' want '$3'"; fail=$((fail+1)); fi; }
run_case() { # name radio_connected tracked_after_start  -> prints last state/controllers
  d=$(mktemp -d); props=$d/props; : > $props
  for c in service logcat sleep; do :; done
  cat > $d/service <<'S'
#!/bin/sh
echo "Service HMDCalibration: found"
S
  cat > $d/logcat <<'S'
#!/bin/sh
exit 0
S
  cat > $d/sleep <<'S'
#!/bin/sh
exit 0
S
  cat > $d/setprop <<S
#!/bin/sh
echo "\$1=\$2" >> $props
S
  cat > $d/stop <<S
#!/bin/sh
rm -f $d/started
S
  cat > $d/start <<S
#!/bin/sh
touch $d/started
S
  # radio always shows \$2 connected controllers; trackingservice lists \$3 before a restart and \$2 after
  cat > $d/syncboss_input_tool <<S
#!/bin/sh
i=0; while [ \$i -lt $2 ]; do echo "device\$i connected"; i=\$((i+1)); done
echo "other (not connected)"
S
  cat > $d/trackinginterface_cli <<S
#!/bin/sh
n=$3; [ -e $d/started ] && n=$2
i=0; while [ \$i -lt \$n ]; do echo "[Device \$i]"; i=\$((i+1)); done
S
  chmod +x $d/*
  PATH=$d:$PATH TRK_WATCH_LOG=$d/log TRK_WATCH_MAX_LOOPS=2 sh "$script" >/dev/null 2>&1
  state=$(grep '^vendor.q1.tracking.state=' $props | tail -1 | cut -d= -f2)
  ctrl=$(grep '^vendor.q1.tracking.controllers=' $props | tail -1 | cut -d= -f2)
  first=$(grep '^vendor.q1.tracking.state=' $props | head -1 | cut -d= -f2)
  seq=$(grep '^vendor.q1.tracking.state=' $props | cut -d= -f2 | tr '\n' ' ')
  echo "$1|$first|$state|$ctrl|$seq"
}
IFS='|' read -r n first state ctrl seq < <(run_case head_only 0 0)
check "head only: starts waiting" "$first" waiting; check "head only: ends ready" "$state" ready; check "head only: 0 controllers" "$ctrl" 0
IFS='|' read -r n first state ctrl seq < <(run_case both_tracked 2 2)
check "both tracked: ready" "$state" ready; check "both tracked: 2 controllers" "$ctrl" 2
IFS='|' read -r n first state ctrl seq < <(run_case cold_boot_none 2 0)
check "cold boot None connected: ends ready after one restart" "$state" ready; check "cold boot: 2 controllers after restart" "$ctrl" 2
check "cold boot: went through restarting" "$(echo "$seq" | grep -c restarting)" 1
echo "RESULT failed=$fail"; [ $fail -eq 0 ]
