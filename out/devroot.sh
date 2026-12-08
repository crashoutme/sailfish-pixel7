set -e
bash /mnt/out/setup.sh >/dev/null
if [ ! -d /build/dev ]; then cp -a /build/rootfs /build/dev; fi
mountpoint -q /build/sdk/rootfs && umount /build/sdk/rootfs
mount --bind /build/dev /build/sdk/rootfs
bash /mnt/out/z.sh install gcc gcc-c++ make libtool autoconf automake pkgconfig wayland-devel wayland-egl-devel vulkan-headers qt5-qmake qt5-qtcore-devel qt5-qtgui-devel qt5-qtdbus-devel qt5-qtplatformsupport-devel systemd-devel glib2-devel mtdev-devel 2>&1 | grep -E 'download size|rror|not found|No provider' || true
chroot /build/dev sh -c 'gcc --version | head -1; qmake -v 2>&1 | tail -1; command -v autoreconf'
