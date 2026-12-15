#!/system/bin/sh
# Test 3-13 diagnostics (bring-up only).
# 1. Brings adb up over USB right away, without waiting for usbd and the
#    USB HAL (they only start at late_start, after the framework begins).
# 2. Every 15 s for 4 minutes, saves dmesg, logcat, props and processes to
#    /lineage-diag on the system partition itself (pstore does not survive a
#    restart on the Quest 1). Read them from stock by mounting system_b ro.
k() { echo "lineage-diag: $*" > /dev/kmsg; }
k "start uptime=$(cut -d' ' -f1 /proc/uptime)"
# Test 6: keep RescueParty from sending us to recovery while we debug.
# Set at "on init", before /data persist props load, so it stays in memory
# only and is never written to the userdata shared with stock.
setprop persist.sys.disable_rescue true
# Test 9: stock sets this persist prop in /data (ours is tmpfs). Without it a modem
# crash restarts the whole headset ("kernel_panic,modem"). Memory only, as above.
setprop persist.vendor.ssr.restart_level ALL_ENABLE
# Test 10: tftp_server (modem remote files) looks in /mnt/vendor/persist.
mkdir -p /mnt/vendor && [ -e /mnt/vendor/persist ] || ln -s /persist /mnt/vendor/persist

G=/config/usb_gadget/g1
mountpoint -q /config || mount -t configfs none /config
mkdir -p $G/strings/0x409 $G/configs/b.1/strings/0x409 $G/functions/ffs.adb
echo 0x2833 > $G/idVendor
echo 0x0183 > $G/idProduct
echo 0x0200 > $G/bcdUSB
getprop ro.serialno > $G/strings/0x409/serialnumber
echo Oculus > $G/strings/0x409/manufacturer
echo "Quest LineageOS" > $G/strings/0x409/product
echo adb > $G/configs/b.1/strings/0x409/configuration
echo 0x1 > $G/os_desc/b_vendor_code
echo MSFT100 > $G/os_desc/qw_sign
echo 1 > $G/os_desc/use
mkdir -p /dev/usb-ffs/adb
chown 2000:1000 /dev/usb-ffs /dev/usb-ffs/adb
chmod 0775 /dev/usb-ffs
chmod 0770 /dev/usb-ffs/adb
mountpoint -q /dev/usb-ffs/adb || mount -t functionfs -o uid=2000,gid=1000,rmode=0770,fmode=0660,no_disconnect=1 adb /dev/usb-ffs/adb
k "gadget made, starting adbd"
setprop ctl.start adbd
n=0
while [ "$(getprop sys.usb.ffs.ready)" != "1" ] && [ $n -lt 40 ]; do sleep 0.5; n=$((n+1)); done
ln -s $G/functions/ffs.adb $G/configs/b.1/f1 2>/dev/null
ln -s $G/configs/b.1 $G/os_desc/b.1 2>/dev/null
UDC=$(ls /sys/class/udc | head -n 1)
echo "$UDC" > $G/UDC
k "usb udc=$UDC ffs.ready=$(getprop sys.usb.ffs.ready) adbd=$(getprop init.svc.adbd)"

mount -o remount,rw / && k "root remounted rw" || k "root remount FAILED"
L=/lineage-diag
mkdir -p $L
chmod 0755 $L
# Test 9: keep the previous boot's logs (a crash reboot would overwrite them).
if [ -f $L/progress.txt ]; then rm -rf $L/prev; mkdir -p $L/prev; mv $L/*.txt $L/prev/ 2>/dev/null; mv $L/tombstones $L/prev/ 2>/dev/null; chmod -R a+rX $L/prev; fi
k "usb udc=$UDC ffs.ready=$(getprop sys.usb.ffs.ready) adbd=$(getprop init.svc.adbd)" 
# Test 13: Android also asks for the renderer at each app start; try Vulkan
# for the UI (hwui's GL surface comes back empty on this GPU driver).
# (test 19) skiavk removed: real Adreno driver draws with the default skiagl
# Test 13: the USB HAL and usbd are off, so nothing re-binds the USB gadget
# when adbd restarts (adb root, framework adb toggles). This watchdog runs for
# the whole boot: every 2 s it restarts adbd if it stopped and re-binds USB.
# Logs are saved every 15 s for 10 minutes, then every 60 s.
usbwatch() {
    if [ "$(getprop init.svc.adbd)" != "running" ]; then
        setprop ctl.start adbd
        [ $restarts -lt 20 ] && k "adbd was $(getprop init.svc.adbd), restarted by watchdog (usb.config=$(getprop sys.usb.config))"
        restarts=$((restarts+1))
    fi
    if [ -z "$(cat $G/UDC 2>/dev/null)" ] && [ "$(getprop sys.usb.ffs.ready)" = "1" ]; then
        ln -s $G/functions/ffs.adb $G/configs/b.1/f1 2>/dev/null
        echo "$UDC" > $G/UDC && k "usb rebound"
    fi
}
savelogs() {
    echo "t=${t}s uptime=$(cut -d' ' -f1 /proc/uptime) boot_completed=$(getprop sys.boot_completed) adbd=$(getprop init.svc.adbd) udc=$(cat $G/UDC 2>/dev/null) usb.config=$(getprop sys.usb.config) adb_enabled=$(grep -o 'name="adb_enabled" value="[0-9]*"' /data/system/users/0/settings_global.xml 2>/dev/null)" >> $L/progress.txt
    dmesg > $L/dmesg.txt 2>&1
    [ $t -eq 0 ] && cp $L/dmesg.txt $L/dmesg-early.txt
    for f in /sys/bus/msm_subsys/devices/*/restart_level; do echo RELATED > $f 2>/dev/null; done
    cat /sys/bus/msm_subsys/devices/*/name /sys/bus/msm_subsys/devices/*/restart_level /sys/bus/msm_subsys/devices/*/state > $L/subsys.txt 2>&1
    logcat -d -b all -v threadtime > $L/logcat.txt 2>&1
    getprop > $L/props.txt 2>&1
    ps -A > $L/ps.txt 2>&1
    ls -la /sys/class/udc /config/usb_gadget/g1/configs/b.1 > $L/usb.txt 2>&1
    if [ -d /data/tombstones ]; then mkdir -p $L/tombstones; cp /data/tombstones/* $L/tombstones/ 2>/dev/null; chmod 0755 $L/tombstones; chmod 0644 $L/tombstones/*; fi
    chmod 0644 $L/*.txt
    sync
}
t=0; last=-1000; done_said=0; restarts=0
while true; do
    usbwatch
    if [ $t -lt 600 ]; then every=15; else every=60; fi
    if [ $((t - last)) -ge $every ]; then savelogs; last=$t; fi
    if [ $done_said -eq 0 ] && [ "$(getprop sys.boot_completed)" = "1" ]; then
        k "boot completed at t=${t}s"; echo "boot completed at t=${t}s" >> $L/progress.txt; done_said=1
    fi
    sleep 2
    t=$((t+2))
done
