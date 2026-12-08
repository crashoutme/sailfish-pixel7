set -e
# remount the chroot helpers after a VM restart
bash /mnt/out/setup.sh >/dev/null
chroot /build/rootfs rpm -qa | sort > /tmp/before
bash /mnt/out/z.sh install lxc python3-base 2>&1 | grep -E 'NEW|download size|^  |rror' || true
chroot /build/rootfs rpm -qa | sort > /tmp/after
chroot /build/rootfs rpm -ql lxc lxc-libs python3-base python3-libs | sed 's|^/||' | while read -r f; do [ -e "/build/rootfs/$f" -o -L "/build/rootfs/$f" ] && [ ! -d "/build/rootfs/$f" -o -L "/build/rootfs/$f" ] && echo "$f"; done > /tmp/files
# container pieces from the LuneOS image
L=/build/lune; mountpoint -q $L || mount -o loop,ro /build/luneos.img $L
A=/build/add; rm -rf $A; mkdir -p $A/usr/sbin $A/usr/bin $A/var/lib/lxc/android/rootfs $A/etc/udev/rules.d $A/usr/local/sbin $A/opt/ramadb/overrides
tar -C /build/rootfs -cf - -T /tmp/files | tar -C $A -xpf -
cp $L/usr/sbin/parse-android-dynparts $A/usr/sbin/
cp $L/usr/bin/mount-apexes.py $A/usr/bin/
cp $L/etc/udev/rules.d/android-system-devs.rules $L/etc/udev/rules.d/65-android.rules $A/etc/udev/rules.d/
grep -vE "^lxc.(hook|apparmor)" $L/var/lib/lxc/android/config > $A/var/lib/lxc/android/config
cat /mnt/out/overlay/container-config.txt >> $A/var/lib/lxc/android/config
install -m755 /mnt/out/overlay/mount-android.sh $A/usr/bin/
install -m755 /mnt/out/overlay/ram-container-prep /mnt/out/overlay/ram-display-ready $A/usr/local/sbin/
install -m644 /mnt/out/overlay/init.gs201.rc /mnt/out/overlay/fingerprint-goodix.rc $A/opt/ramadb/overrides/
cp $A/usr/sbin/parse-android-dynparts /build/rootfs/tmp/p; echo "dynparts libs:"; chroot /build/rootfs ldd /tmp/p; rm /build/rootfs/tmp/p
head -3 $A/usr/bin/mount-apexes.py; chroot /build/rootfs sh -c 'command -v python3 dmsetup lxc-start lxc-attach'
# parse-android-dynparts needs LuneOS's newer libstdc++; keep it private to that tool.
mkdir -p $A/opt/ramadb/dynparts
mv $A/usr/sbin/parse-android-dynparts $A/opt/ramadb/dynparts/bin
cp -L $L/usr/lib/libstdc++.so.6 $A/opt/ramadb/dynparts/
printf '#!/bin/sh\nLD_LIBRARY_PATH=/opt/ramadb/dynparts exec /opt/ramadb/dynparts/bin "$@"\n' > $A/usr/sbin/parse-android-dynparts
chmod 755 $A/usr/sbin/parse-android-dynparts
cp $A/opt/ramadb/dynparts/bin /build/rootfs/tmp/p; cp $A/opt/ramadb/dynparts/libstdc++.so.6 /build/rootfs/tmp/
echo "retest:"; chroot /build/rootfs env LD_LIBRARY_PATH=/tmp ldd /tmp/p | grep -c 'not found' || true; rm /build/rootfs/tmp/p /build/rootfs/tmp/libstdc++.so.6
for c in dmsetup lxc-start lxc-attach findmnt mountpoint losetup; do echo "$c: $(chroot /build/rootfs sh -c "command -v $c" || echo MISSING)"; done
tar --numeric-owner -C $A -czf /mnt/out/container-add.tar.gz . ; ls -l /mnt/out/container-add.tar.gz
