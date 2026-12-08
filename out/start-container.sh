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
[ -x /usr/local/sbin/mount-radio ] && { /usr/local/sbin/mount-radio || echo "modem unavailable"; }
for n in binder hwbinder vndbinder; do [ -e /dev/$n ] || ln -s /dev/binderfs/$n /dev/$n; done
lxc-info -n android 2>/dev/null | grep -q RUNNING || lxc-start -n android -d -l DEBUG -o /userdata/lxc-android.log -- /init
sleep 10
lxc-info -n android
/usr/local/sbin/ram-display-ready </dev/null
