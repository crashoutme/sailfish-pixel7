set -e
D=/build/dev
rm -rf $D/src $D/hyb; cp -a /mnt/target/src $D/src; mkdir -p $D/hyb
for m in proc dev; do mountpoint -q $D/$m || mount --bind /$m $D/$m; done
chroot $D env PKG_CONFIG_PATH=/usr/lib/pkgconfig:/usr/lib64/pkgconfig sh -ec '
cd /src/android-headers && make install PREFIX=/usr >/dev/null && pkg-config --modversion android-headers
cd /src/libhybris/libhybris/hybris
NOCONFIGURE=1 ./autogen.sh >/src/autogen.log 2>&1 || autoreconf -fi >>/src/autogen.log 2>&1
./configure --prefix=/usr --libdir=/usr/lib64 --enable-wayland --enable-property-cache --enable-arch=arm64 \
  --with-default-hybris-ld-library-path=/usr/libexec/droid-hybris/system/lib64:/system/lib64:/vendor/lib64:/odm/lib64:/vendor/lib64/hw:/vendor/lib64/egl >/src/configure.log 2>&1
make -j8 >/src/make.log 2>&1
make install >/src/install.log 2>&1
make install DESTDIR=/hyb >>/src/install.log 2>&1
'
ls $D/hyb/usr/lib64 | head -60; ls $D/hyb/usr/lib64/libhybris $D/hyb/usr/lib64/libhybris/linker 2>/dev/null
