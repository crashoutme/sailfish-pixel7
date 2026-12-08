# Run in the build VM as root after devroot.sh and build-hybris.sh: pulseaudio-modules-droid.
set -e
bash /mnt/out/z.sh install pulseaudio-devel expat-devel meson ninja libtool-ltdl-devel alsa-lib-devel git
D=/build/dev
[ -d $D/src/pamd ] || git clone --depth 1 -b 14.2.116 --recurse-submodules https://github.com/mer-hybris/pulseaudio-modules-droid $D/src/pamd
chroot $D env PKG_CONFIG_PATH=/usr/lib/pkgconfig:/usr/lib64/pkgconfig sh -ec '
cd /src/pamd
echo 14.2.116 > .tarball-version
rm -rf build /src/pamd-out
meson setup build --prefix=/usr --libdir=/usr/lib64 -Ddroid-device=panther
ninja -C build
DESTDIR=/src/pamd-out ninja -C build install
'
tar --numeric-owner -C $D/src/pamd-out -czf /mnt/out/pamd-droid.tar.gz usr/lib64/pulse-17.0
