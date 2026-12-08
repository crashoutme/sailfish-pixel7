#!/bin/bash
set -euo pipefail

O=/mnt/out/overlay; S=/build/stage
rm -rf $S; cp -a /build/rootfs $S
rm -rf $S/home/.zypp-cache
mkdir -p $S/opt/ramadb $S/usr/local/sbin $S/android $S/userdata $S/var/lib/lxc/android/rootfs $S/media/internal $S/media/cryptofs $S/lib/modules
install -m755 $O/adbd $S/opt/ramadb/; install -m644 $O/libbsd.so.0 $O/libmd.so.0 $S/opt/ramadb/
install -m644 $O/adb_keys $S/adb_keys
# The borrowed adbd expects the loader under /usr/lib.
ln -s /lib/ld-linux-aarch64.so.1 $S/usr/lib/ld-linux-aarch64.so.1
install -m755 $O/sfos-ram-adbd $S/usr/local/sbin/
install -m644 $O/sfos-ram-adbd.service $S/etc/systemd/system/
mkdir -p $S/etc/systemd/system/sysinit.target.wants
ln -s ../sfos-ram-adbd.service $S/etc/systemd/system/sysinit.target.wants/
install -m755 $O/sfos-failsafe $S/usr/local/sbin/
install -m644 $O/sfos-failsafe.service $S/etc/systemd/system/
ln -s ../sfos-failsafe.service $S/etc/systemd/system/sysinit.target.wants/
mkdir -p $S/etc/systemd/journald.conf.d
printf '[Journal]\nForwardToKMsg=yes\nMaxLevelKMsg=info\n' > $S/etc/systemd/journald.conf.d/ramboot.conf
tar --numeric-owner -C $S -xzf /mnt/out/container-add.tar.gz
install -m755 /mnt/out/start-container.sh $S/usr/local/sbin/start-container
install -m755 /mnt/out/persist/mount-radio.sh $S/usr/local/sbin/mount-radio
install -D -m644 /mnt/out/persist/99-pixel7-camera.rules $S/etc/udev/rules.d/99-pixel7-camera.rules
install -D -m644 /mnt/out/persist/71-pixel7-camera.conf $S/var/lib/environment/nemo/71-pixel7-camera.conf
mkdir -p $S/tmp/camera; cp /mnt/out/camera-rpms/*.rpm $S/tmp/camera/
chroot $S /bin/sh -c 'rpm -U --nodeps /tmp/camera/*.rpm'; rm -rf $S/tmp/camera
# Video recording needs the rebuilt library (see out/gstfix/).
install -m755 /mnt/out/gstfix/libgstdroid-1.0.so $S/usr/lib64/libgstdroid-1.0.so.1.0.0
tar --numeric-owner -C $S -xzf /mnt/out/hybris-add.tar.gz
install -m755 $O/tls-padding.so $S/opt/ramadb/
mkdir -p $S/usr/local/share/sfos-ram
install -m644 /mnt/out/hybris-env.sh $S/usr/local/share/sfos-ram/
install -m755 /mnt/out/run-lipstick.sh $S/usr/local/sbin/run-lipstick
install -m755 $S/usr/bin/lipstick $S/usr/local/share/sfos-ram/lipstick
chroot $S /sbin/ldconfig
# Wi-Fi files (loaded by hand for now, not at boot).
install -m644 /mnt/out/rfkill.ko /mnt/out/load-wifi.py $S/usr/local/share/sfos-ram/
# Bluetooth (needs out/bt-rpms and the modules from kbuild/bt.sh copied to out/bt/).
install -D -m755 /mnt/out/load-bt.py $S/usr/local/sbin/load-bt
mkdir -p $S/usr/local/share/sfos-ram/bt; install -m644 /mnt/out/bt/*.ko $S/usr/local/share/sfos-ram/bt/
mkdir -p $S/tmp/bt; cp /mnt/out/bt-rpms/*.rpm $S/tmp/bt/
chroot $S /bin/sh -c 'rpm -U --nodeps /tmp/bt/*.rpm'; rm -rf $S/tmp/bt
install -D -m644 /mnt/out/persist/bluebinder-pixel7.conf $S/etc/systemd/system/bluebinder.service.d/pixel7.conf
mkdir -p $S/etc/systemd/system/sailfish-wifi.service.wants
ln -sf /usr/lib/systemd/system/bluebinder.service $S/etc/systemd/system/sailfish-wifi.service.wants/
install -m755 /mnt/out/persist/bt-audio-switch.sh $S/usr/local/bin/bt-audio-switch
install -D -m644 /mnt/out/persist/bt-audio-switch.service $S/etc/systemd/user/bt-audio-switch.service
mkdir -p $S/etc/systemd/user/pulseaudio.service.wants
ln -sf ../bt-audio-switch.service $S/etc/systemd/user/pulseaudio.service.wants/
install -m644 /mnt/out/mali_kbase.ko $S/usr/local/share/sfos-ram/
install -m755 /mnt/out/load-mali.py $S/usr/local/share/sfos-ram/
tar -xzf /mnt/out/pamd-droid.tar.gz -C $S
install -m755 /mnt/out/persist/setup-audio.sh $S/usr/local/sbin/setup-audio
install -m644 /mnt/out/persist/20.pixel7-sounds.ini $S/etc/profiled/
# Stock touch tone levels are barely audible on the Pixel's speaker.
sed -i 's/^touchscreen.sound.level = .*/touchscreen.sound.level = 0;80;90;100/' $S/usr/share/ngfd/plugins.d/50-profile.ini
# Without this the sound/button policy service cannot register on the system bus.
install -m644 /mnt/out/persist/resource-manager.conf $S/etc/dbus-1/system.d/
# 2.5x graphics for the Pixel's screen. Skipped deps are the z2.5 art for encryption-unlock and upgrade screens.
mkdir -p $S/tmp/z25; cp /mnt/out/z25/*.rpm $S/tmp/z25/
chroot $S /bin/sh -c 'rpm -U --nodeps /tmp/z25/*.rpm'; rm -rf $S/tmp/z25
install -m644 /mnt/out/90-pixel7-scale.txt $S/etc/dconf/db/vendor-variant.d/
chroot $S /usr/bin/dconf update
# Mobile radio (needs out/radio-rpms and build-radio.sh). Network registration does not work yet.
mkdir -p $S/tmp/radio; cp /mnt/out/radio-rpms/*.rpm $S/tmp/radio/
chroot $S /bin/sh -c 'rpm -U --nodeps /tmp/radio/*.rpm && groupadd -g 1001 radio && useradd -u 1001 -g radio -M -s /sbin/nologin radio'; rm -rf $S/tmp/radio
install -m755 /mnt/out/radio-built/libgbinder-radio.so.1.6.1 $S/usr/lib64/
install -m755 /mnt/out/radio-built/binderplugin.so $S/usr/lib64/ofono/plugins/
install -m644 /mnt/out/persist/binder.conf $S/etc/ofono/binder.conf
install -m644 /mnt/out/persist/gbinder.conf $S/etc/gbinder.conf
mkdir -p $S/tmp/cell; cp /mnt/out/cellular-rpms/*.rpm $S/tmp/cell/
chroot $S /bin/sh -c 'rpm -U --nodeps /tmp/cell/*.rpm'; rm -rf $S/tmp/cell
install -m755 /mnt/out/persist/radio-watch.sh $S/usr/local/sbin/radio-watch
install -m644 /mnt/out/persist/radio-watch.service $S/etc/systemd/system/
mkdir -p $S/etc/systemd/system/multi-user.target.wants
ln -sf ../radio-watch.service $S/etc/systemd/system/multi-user.target.wants/
# First boot is shell only: keep Sailfish away from USB, power control and the UI.
for u in usb-moded start-user-session autologin@100000; do ln -sfn /dev/null $S/etc/systemd/system/$u.service; done
ln -sfn /usr/lib/systemd/system/multi-user.target $S/etc/systemd/system/default.target
# The driver's second interface (wlan1) crashed the kernel when handed to the network manager.
f=$S/etc/connman/main.conf
if grep -q '^NetworkInterfaceBlacklist' $f 2>/dev/null; then sed -i '/^NetworkInterfaceBlacklist/ s/$/,wlan1/' $f
elif grep -q '^\[General\]' $f 2>/dev/null; then sed -i '/^\[General\]/a NetworkInterfaceBlacklist=wlan1,p2p,rmnet,dummy' $f
else mkdir -p $S/etc/connman; printf '[General]\nNetworkInterfaceBlacklist=wlan1,p2p,rmnet,dummy\n' >> $f; fi
echo "connman: $(grep NetworkInterfaceBlacklist $f)"
SIZE=1500M; DEST=/mnt/out
if [ "${PERSIST:-}" = 1 ]; then
    SIZE=8G; DEST=/mnt/out/persist
    install -m644 /mnt/out/persist/sailfish-ui.service $S/etc/systemd/system/
    mkdir -p $S/etc/systemd/system/multi-user.target.wants
    ln -s ../sailfish-ui.service $S/etc/systemd/system/multi-user.target.wants/
    # The failsafe deliberately panics a RAM boot; never on an installed system.
    rm $S/etc/systemd/system/sysinit.target.wants/sfos-failsafe.service
    install -m755 /mnt/out/persist/mark-boot-ok.sh $S/usr/local/sbin/mark-boot-ok
    install -m644 /mnt/out/persist/sailfish-boot-ok.service $S/etc/systemd/system/
    ln -s ../sailfish-boot-ok.service $S/etc/systemd/system/multi-user.target.wants/
    install -m755 /mnt/out/persist/start-wifi.sh $S/usr/local/sbin/start-wifi
    install -m644 /mnt/out/persist/sailfish-wifi.service $S/etc/systemd/system/
    ln -s ../sailfish-wifi.service $S/etc/systemd/system/multi-user.target.wants/
    install -m755 /mnt/out/persist/no-pmksa.so $S/usr/local/share/sfos-ram/
    cp /mnt/out/persist/setup-user.sh $S/tmp/ && chroot $S /bin/sh /tmp/setup-user.sh && rm $S/tmp/setup-user.sh
    # Container setup insisted on a RAM-backed /userdata.
    sed -i 's#^findmnt -n -o FSTYPE /userdata | grep -qx tmpfs$#& || [ -e /userdata/installed ]#' $S/usr/local/sbin/ram-container-prep
    grep -q 'userdata/installed' $S/usr/local/sbin/ram-container-prep
fi
rm -f /build/rootfs.img; truncate -s $SIZE /build/rootfs.img
mkfs.ext4 -q -F -d $S /build/rootfs.img
set +e; echo "adbd test:"; chroot $S env LD_LIBRARY_PATH=/opt/ramadb timeout 3 /opt/ramadb/adbd 2>&1 | head -5; echo "adbd exit ${PIPESTATUS[0]}"; set -e
e2fsck -fn /build/rootfs.img >/dev/null && echo fsck-ok
sha256sum /build/rootfs.img | cut -d' ' -f1 > $DEST/rootfs.img.sha256
gzip -c /build/rootfs.img > $DEST/sfos-rootfs.img.gz
ls -l $DEST/sfos-rootfs.img.gz; cat $DEST/rootfs.img.sha256
