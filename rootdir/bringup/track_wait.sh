#!/system/bin/sh
# Start trackingservice only once the HMDCalibration binder service is registered
# (trackingservice does not retry that connection). Gives up waiting after 60 s.
i=0
while [ $i -lt 60 ]; do
  if service check HMDCalibration | grep -q ': found'; then break; fi
  sleep 1
  i=$((i+1))
done
sleep 2
start trackingservice
