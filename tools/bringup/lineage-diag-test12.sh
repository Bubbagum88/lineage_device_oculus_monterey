#!/system/bin/sh
# Test 3-6 diagnostics (bring-up only).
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
i=0
while [ $i -lt 16 ]; do
    t=$((i*15))
    echo "t=${t}s uptime=$(cut -d' ' -f1 /proc/uptime) boot_completed=$(getprop sys.boot_completed)" >> $L/progress.txt
    dmesg > $L/dmesg.txt 2>&1
    [ $i -eq 0 ] && cp $L/dmesg.txt $L/dmesg-early.txt
    for f in /sys/bus/msm_subsys/devices/*/restart_level; do echo RELATED > $f 2>/dev/null; done
    cat /sys/bus/msm_subsys/devices/*/name /sys/bus/msm_subsys/devices/*/restart_level /sys/bus/msm_subsys/devices/*/state > $L/subsys.txt 2>&1
    logcat -d -b all -v threadtime > $L/logcat.txt 2>&1
    getprop > $L/props.txt 2>&1
    ps -A > $L/ps.txt 2>&1
    ls -la /sys/class/udc /config/usb_gadget/g1/configs/b.1 > $L/usb.txt 2>&1
    # Test 6: crash dumps (with memory maps) for SurfaceFlinger and others.
    if [ -d /data/tombstones ]; then mkdir -p $L/tombstones; cp /data/tombstones/* $L/tombstones/ 2>/dev/null; chmod 0755 $L/tombstones; chmod 0644 $L/tombstones/*; fi
    chmod 0644 $L/*.txt
    # Rebind USB if adbd restarted (e.g. after "adb root") before usbd and the
    # USB HAL take over at late_start.
    if [ -z "$(getprop init.svc.usbd)" ] && [ -z "$(cat $G/UDC)" ]; then
        n=0
        while [ "$(getprop sys.usb.ffs.ready)" != "1" ] && [ $n -lt 20 ]; do sleep 0.5; n=$((n+1)); done
        echo "$UDC" > $G/UDC && k "usb rebound"
    fi
    sync
    [ "$(getprop sys.boot_completed)" = "1" ] && { k "boot completed at t=${t}s"; echo "boot completed" >> $L/progress.txt; sync; exit 0; }
    sleep 15
    i=$((i+1))
done
k "done logging after 240 s"
echo "done after 240 s" >> $L/progress.txt
sync
