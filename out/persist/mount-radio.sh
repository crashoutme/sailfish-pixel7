#!/bin/sh
# Mount the partitions the modem needs, before Android starts. Only efs, efs_backup and
# modem_userdata become writable; they hold the IMEI and radio calibration, so back them
# up first. They are mounted here and never formatted: Android's own fstab marks them
# "formattable", and a mounted device cannot be formatted from under us.
dev() { for p in /sys/class/block/sd*; do grep -qx "PARTNAME=$1" $p/uevent && echo /dev/${p##*/}; done; }
for n in efs efs_backup modem_userdata; do
    d=$(dev $n); m=/mnt/vendor/$n
    mkdir -p $m
    mountpoint -q $m && continue
    [ -n "$d" ] || { echo "radio: no $n partition"; exit 1; }
    blockdev --setrw $d && mount -t f2fs -o noatime,sync,nosuid,nodev $d $m || {
        blockdev --setro $d; echo "radio: could not mount $n, leaving it read-only"; exit 1; }
done
m=/mnt/vendor/modem_img
mkdir -p $m
mountpoint -q $m || mount -t ext4 -o ro,noatime $(dev modem_a) $m || echo "radio: modem image is not a filesystem"
# persist is only ever read: the block device stays read-only.
m=/mnt/vendor/persist
mkdir -p $m
mountpoint -q $m || mount -t ext4 -o ro,noload,noatime $(dev persist) $m || echo "radio: could not mount persist"
