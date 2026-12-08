#!/bin/sh
# Start the Pixel's Android container inside the RAM-booted Sailfish.
set -e
# Everything must be read-only, except userdata and its disk on an installed system.
ud=""
for p in /sys/class/block/sd*; do grep -qx PARTNAME=userdata $p/uevent && ud=${p##*/}; done
installed=""; [ -e /userdata/installed ] && installed=1
for p in /sys/class/block/sd*; do
    n=${p##*/}
    # The modem's partitions are deliberately writable once mounted by mount-radio.
    grep -qxE 'PARTNAME=(efs|efs_backup|modem_userdata)' $p/uevent && continue
    if [ -n "$installed" ]; then case $n in "$ud"|"${ud%%[0-9]*}") continue;; esac; fi
    [ "$(cat $p/ro)" = 1 ] || { echo "storage is writable, stopping"; exit 1; }
done
mkdir -p /userdata/overrides /apex /mnt
cp /opt/ramadb/overrides/*.rc /userdata/overrides/
/usr/bin/mount-android.sh
# Patched GPU driver; without it any sandboxed app that draws panics the kernel.
grep -q '^mali_kbase ' /proc/modules || /usr/local/share/sfos-ram/load-mali.py
/usr/local/sbin/ram-container-prep
# Google's camera HAL cannot see libcamera_metadata from its apex: give it a copy.
rc=android.hardware.camera.provider@2.7-service-google-apex.rc
sed '/^service vendor.camera-provider/a\    setenv LD_LIBRARY_PATH /camlibs' /android/vendor/etc/init/$rc > /userdata/overrides/camera-provider.rc
# minimediaservice (Android 16) needs the newer library too, or it rejects both cameras' metadata.
sed '/^service minimedia /a\    setenv LD_LIBRARY_PATH /camlibs' /android/system/etc/init/servicemanager.rc > /userdata/overrides/servicemanager.rc
# Android's init skips rc files that are group- or world-writable.
chmod 644 /userdata/overrides/servicemanager.rc /userdata/overrides/camera-provider.rc
mkdir -p /var/lib/lxc/android/rootfs/camlibs
# It must be the one from the phone's own stock system partition (read-only here).
mkdir -p /run/stock-system
mount -t ext4 -o ro,noload /dev/mapper/dynpart-system_a /run/stock-system &&
    { cp /run/stock-system/system/lib64/libcamera_metadata.so /var/lib/lxc/android/rootfs/camlibs/ || true; umount /run/stock-system; }
# Android's ueventd rules are not applied here; the camera HAL runs unprivileged.
chown 1000:1000 /dev/lwis* /dev/janeiro && chmod 660 /dev/lwis* /dev/janeiro || echo "camera devices missing"
chown 1000:1006 /dev/gxp && chmod 666 /dev/gxp /dev/edgetpu-soc || true
chmod 444 /dev/dma_heap/video_system /dev/dma_heap/video_system-uncached /dev/dma_heap/sensor_direct_heap || true
[ -x /usr/local/sbin/mount-radio ] && { /usr/local/sbin/mount-radio || echo "modem unavailable"; }
# Android libraries in Sailfish apps open ashmem as /dev/ashmem<boot id> (video recording needs it).
ashmem=/dev/ashmem$(cat /proc/sys/kernel/random/boot_id)
[ -e "$ashmem" ] || mknod -m 666 "$ashmem" c $(awk '$2 == "ashmem" { print 10, $1 }' /proc/misc) || echo "no ashmem node"
for n in binder hwbinder vndbinder; do [ -e /dev/$n ] || ln -s /dev/binderfs/$n /dev/$n; done
lxc-info -n android 2>/dev/null | grep -q RUNNING || lxc-start -n android -d -l DEBUG -o /userdata/lxc-android.log -- /init
sleep 10
# Sailfish apps need Android's list of software codecs (AAC for video sound),
# which is in an apex that is only mounted inside the container.
list=apex/com.android.media.swcodec/etc/media_codecs.xml
mkdir -p /${list%/*}
lxc-attach -n android -- /system/bin/cat /$list </dev/null >/$list || echo "no software codec list"
chmod 644 /$list   # the apps run as the user, and this script runs with a tight umask
# Bluetooth: the HAL's accelerated start (chip pre-powered) fails here and crashes it.
lxc-attach -n android -- /system/bin/setprop persist.bluetooth.disable.accelerate.bt.on true </dev/null
# The camera HAL puts the maker and model into each photo and fails without them.
# Take them from the phone's stock product partition (read-only here).
mkdir -p /run/stock-product
if mount -t ext4 -o ro,noload /dev/mapper/dynpart-product_a /run/stock-product; then
    grep -E '^ro\.product\.product\.(brand|device|manufacturer|model|name)=' /run/stock-product/etc/build.prop |
    while IFS='=' read -r key value; do
        lxc-attach -n android -- /system/bin/setprop "$key" "$value" </dev/null || true
    done
    umount /run/stock-product
fi
lxc-info -n android
/usr/local/sbin/ram-display-ready </dev/null
