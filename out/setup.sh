#!/bin/bash
set -euo pipefail
S=/build/sdk
mkdir -p $S /build/rootfs
[ -x $S/usr/bin/zypper ] || tar --numeric-owner -xpf /mnt/target/t.tar -C $S
for m in proc sys dev dev/pts; do mountpoint -q $S/$m || mount --bind /$m $S/$m; done
mkdir -p $S/rootfs; mountpoint -q $S/rootfs || mount --bind /build/rootfs $S/rootfs
rm -f $S/etc/resolv.conf; cp -L /etc/resolv.conf $S/etc/resolv.conf
R=$S/build-repos; mkdir -p $R
V=https://releases.jolla.com
for p in jolla:releases/5.1.0.11/jolla hotfixes:releases/5.1.0.11/hotfixes common:releases/5.1.0.11/jolla-hw/adaptation-common apps:jolla-apps/5.1.0.11; do
  n=${p%%:*}; u=${p#*:}; [ $n = apps ] && url=$V/$u/aarch64/ || url=$V/$u/aarch64/
  printf '[%s]\nname=%s\nbaseurl=%s\nenabled=1\ngpgcheck=0\ntype=rpm-md\n' $n $n $url > $R/$n.repo
done
chroot $S zypper -n --reposd-dir /build-repos --root /rootfs --no-gpg-checks refresh
