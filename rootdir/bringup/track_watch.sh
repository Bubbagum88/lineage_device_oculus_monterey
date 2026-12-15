#!/system/bin/sh
# trk_watch v2 (test 39): restart trackingservice once controllers are on the radio.
# Always logs what it waits for and what it decides to /data/local/tmp/track_watch.log.
LOG=/data/local/tmp/track_watch.log
log() { echo "$(date '+%m-%d %H:%M:%S') $*" >> $LOG; }
radio_count() { syncboss_input_tool --list 2>&1 | tr -d '\r' | grep -c 'connected$'; }   # '(not connected)' ends in ')' so it is not counted
tracked() { trackinginterface_cli ls 2>&1 | grep -ci 'none connected'; }   # 1 = none tracked
tracked_n() { trackinginterface_cli ls 2>&1 | grep -c '\[Device'; }
echo "start $(date) uid=$(id) pid=$$" > $LOG
log "ls -ld /data/local/tmp: $(ls -ld /data/local/tmp)"
logcat -G 16M 2>/dev/null && log "logd buffer set to 16M"
# 1. wait for the calibration binder (trackingservice never retries it)
i=0
while [ $i -lt 60 ]; do
  service check HMDCalibration 2>&1 | grep -q ': found' && break
  i=$((i+1)); sleep 1
done
log "HMDCalibration wait: ${i}s (60 = gave up)"
# 2. wait up to 30 s for a controller to show as connected on the radio
i=0
while [ $i -lt 30 ]; do
  [ "$(radio_count)" -ge 1 ] && break
  i=$((i+1)); sleep 1
done
log "radio wait: ${i}s, radio_count=$(radio_count) (30 = none seen)"
restarts=0
last=0
restart_ts() {
  restarts=$((restarts+1))
  log "restart #$restarts: stop/start trackingservice (radio=$(radio_count) tracked=$(tracked_n))"
  stop trackingservice; sleep 1; start trackingservice
  j=0
  while [ $j -lt 30 ]; do
    sleep 2; j=$((j+2))
    n=$(tracked_n)
    [ "$n" -ge "$(radio_count)" ] && [ "$n" -ge 1 ] && break
  done
  log "after restart #$restarts: ${j}s, tracked=$(tracked_n) radio=$(radio_count)"
  last=$(date +%s)
}
# 3. first decision: restart once if the radio sees controllers but trackingservice doesn't
if [ "$(radio_count)" -ge 1 ] && [ "$(tracked_n)" -lt "$(radio_count)" ]; then
  restart_ts
else
  log "no restart needed at start (radio=$(radio_count) tracked=$(tracked_n))"
fi
# 4. keep watching: controllers that wake later get picked up (cooldown 45 s, max 5)
while true; do
  sleep 5
  r=$(radio_count); t=$(tracked_n)
  if [ "$r" -gt "$t" ] && [ $restarts -lt 5 ]; then
    now=$(date +%s)
    if [ $((now-last)) -ge 45 ]; then
      log "mismatch radio=$r tracked=$t"
      restart_ts
    fi
  fi
done
