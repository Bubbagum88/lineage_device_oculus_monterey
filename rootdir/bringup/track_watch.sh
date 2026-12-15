#!/system/bin/sh
# trackingservice only picks up controllers that are connected when it starts
# (test 34/35 finding). After boot the controllers connect later, so watch: when the
# SyncBoss HAL reports more connected controllers than trackingservice lists,
# restart trackingservice once (then wait, so a slow start is not restarted again).
LOG=/data/local/tmp/track_watch.log
cool=0
while true; do
  sleep 5
  [ $cool -gt 0 ] && cool=$((cool-5)) && continue
  conn=$(syncboss_input_tool --list 2>/dev/null | grep -c ' connected$')
  have=$(trackinginterface_cli ls 2>/dev/null | grep -c '\[Device')
  if [ "$conn" -gt "$have" ]; then
    sleep 3
    conn2=$(syncboss_input_tool --list 2>/dev/null | grep -c ' connected$')
    have2=$(trackinginterface_cli ls 2>/dev/null | grep -c '\[Device')
    if [ "$conn2" -gt "$have2" ]; then
      echo "$(date) hal=$conn2 ts=$have2: restarting trackingservice" >> $LOG
      stop trackingservice
      sleep 3
      start trackingservice
      cool=45
    fi
  fi
done
