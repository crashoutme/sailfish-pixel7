#!/bin/zsh
# Put Sailfish on the Pixel 7's userdata partition. ERASES all Android data.
# Start with the phone in the bootloader. Flashes nothing else: the kernel is only RAM-booted here.
set -e
here=${0:A:h}
W=/path/to/luneos-work
S=YOUR_SERIAL
ram=LUNEOS-RAM-PANTHER
[[ $1 == --erase-android ]] || { print "refusing: pass --erase-android"; exit 1 }
[[ $(fastboot -s $S getvar product 2>&1) == *panther* ]] || { print "not a panther in the bootloader"; exit 1 }
fastboot -s $S format:ext4 userdata
fastboot -s $S boot "$here/../../kbuild/persist/boot.img"
adb -s $ram wait-for-device
adb -s $ram shell 'set -e; grep -q " /tmpmnt ext4 " /proc/mounts; mkdir -p /tmpmnt/android-data/misc/adb; cp /adb_keys /tmpmnt/android-data/misc/adb/adb_keys'
adb -s $ram push "$here/sfos-rootfs.img.gz" /tmpmnt/payload.gz
adb -s $ram shell 'set -e; gzip -dc /tmpmnt/payload.gz >/tmpmnt/rootfs.img; rm /tmpmnt/payload.gz'
adb -s $ram push "$W/android-rootfs-transfer.gz" /tmpmnt/payload.gz
adb -s $ram shell 'set -e; gzip -dc /tmpmnt/payload.gz >/tmpmnt/android-rootfs.img; rm /tmpmnt/payload.gz'
got=$(adb -s $ram shell 'sha256sum /tmpmnt/rootfs.img' | cut -d' ' -f1)
[[ $got == $(<"$here/rootfs.img.sha256") ]] || { print "rootfs checksum mismatch"; exit 1 }
adb -s $ram shell 'sync; touch /tmpmnt/installed; sync'
print "Installed. Sailfish is starting from the phone's storage."
