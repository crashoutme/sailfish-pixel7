# Run in the build VM as root after devroot.sh: libgbinder-radio and ofono-binder-plugin
# with the Pixel 7 fixes in out/radio-patches.
set -e
bash /mnt/out/z.sh install glib2-devel libglibutil-devel libgbinder-devel libgbinder-radio-devel libofonobinderpluginext-devel ofono-devel libmce-glib-devel rpm-devel
D=/build/dev
for p in "libgbinder-radio 1.6.1" "ofono-binder-plugin 1.1.25"; do
    set -- $p
    [ -d $D/src/$1 ] || git clone --depth 1 -b $2 https://github.com/mer-hybris/$1 $D/src/$1
    git -C $D/src/$1 checkout -q .
    git -C $D/src/$1 apply /mnt/out/radio-patches/$1.patch
    chroot $D sh -c "cd /src/$1 && make -s clean && make -s release KEEP_SYMBOLS=1"
done
mkdir -p /mnt/out/radio-built
cp $D/src/libgbinder-radio/build/release/libgbinder-radio.so.1.6.1 $D/src/ofono-binder-plugin/build/release/binderplugin.so /mnt/out/radio-built/
