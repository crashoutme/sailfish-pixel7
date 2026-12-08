#!/bin/sh
# Tell the Pixel's bootloader this slot booted, as Android does, so it never falls back
# to the other slot. devinfo is writable only while the vendor boot HAL records it.
dev=""
for p in /sys/class/block/sd*; do grep -qx PARTNAME=devinfo $p/uevent && dev=/dev/${p##*/}; done
[ -n "$dev" ] || exit 1
bootctl() { lxc-attach -n android -- /system/bin/bootctl "$@" </dev/null; }
disk=${dev%%[0-9]*}
blockdev --setrw $disk; blockdev --setrw $dev
trap 'blockdev --setro $dev; blockdev --setro $disk' EXIT
bootctl mark-boot-successful || exit 1
sync
[ "$(bootctl is-slot-marked-successful "$(bootctl get-current-slot)")" = 1 ] || exit 1
echo "boot marked successful"
