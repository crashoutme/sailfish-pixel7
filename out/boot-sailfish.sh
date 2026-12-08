#!/bin/zsh
# Boot Sailfish on the Pixel 7 from RAM. Run with the phone in the bootloader. Flashes nothing.
set -e
here=${0:A:h}
W=/path/to/luneos-work
ram=LUNEOS-RAM-PANTHER
fastboot -s YOUR_SERIAL boot "$here/../kbuild/boot.img"
adb -s $ram wait-for-device
adb -s $ram shell 'set -e; grep -q "^tmpfs /tmpmnt tmpfs " /proc/mounts; for n in /sys/class/block/sd*/ro; do [ "$(cat $n)" = 1 ]; done; mkdir -p /tmpmnt/android-data/misc/adb; cp /adb_keys /tmpmnt/android-data/misc/adb/adb_keys'
adb -s $ram push "$here/sfos-rootfs.img.gz" /tmpmnt/payload.gz
adb -s $ram shell 'set -e; gzip -dc /tmpmnt/payload.gz >/tmpmnt/rootfs.img; rm /tmpmnt/payload.gz'
adb -s $ram push "$W/android-rootfs-transfer.gz" /tmpmnt/payload.gz
adb -s $ram shell 'set -e; gzip -dc /tmpmnt/payload.gz >/tmpmnt/android-rootfs.img; rm /tmpmnt/payload.gz'
got=$(adb -s $ram shell 'sha256sum /tmpmnt/rootfs.img' | cut -d' ' -f1)
[[ $got == $(<"$here/rootfs.img.sha256") ]] || { print "rootfs checksum mismatch"; exit 1 }
adb -s $ram shell 'touch /tmpmnt/start-luneos'
print "Handed off; waiting for SFOS-PANTHER"
sf=SFOS-PANTHER
adb -s $sf wait-for-device
sleep 30
adb -s $sf shell /usr/local/sbin/start-container </dev/null
adb -s $sf shell 'setsid nohup /usr/local/sbin/run-lipstick >/userdata/lipstick.log 2>&1 </dev/null & sleep 5' </dev/null
print "Sailfish home screen starting; give it about a minute"
