set -e
D=/build/dev
chroot $D env PKG_CONFIG_PATH=/usr/lib/pkgconfig:/usr/lib64/pkgconfig sh -ec '
/sbin/ldconfig
cd /src/qt5-qpa-hwcomposer-plugin
rm -rf build; mkdir build; cd build
qmake ../hwcomposer/hwcomposer.pro >/src/qmake.log 2>&1 || { cat /src/qmake.log; exit 1; }
make -j8 >/src/qpa.log 2>&1 || { grep -m12 -B3 "error" /src/qpa.log; exit 1; }
make install INSTALL_ROOT=/hyb >>/src/qpa.log 2>&1
'
find $D/hyb -name "*hwcomposer*" | head; 
cp -a $D/usr/lib64/libmtdev.so.1* $D/hyb/usr/lib64/
cd $D/hyb && tar --numeric-owner --exclude="*.la" -czf /mnt/out/hybris-add.tar.gz . && ls -l /mnt/out/hybris-add.tar.gz
