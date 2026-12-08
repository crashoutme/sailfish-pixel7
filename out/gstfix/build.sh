#!/bin/sh
# Runs in the Sailfish build chroot. Builds only libgstdroid-1.0.
set -e
cd /tmp/gstsrc
v=$(sed -n "s/.*version *: *'\([0-9.]*\)'.*/\1/p" meson.build | head -1)
printf '#define VERSION "%s"\n#define PACKAGE "gst-droid"\n#define SYSCONFDIR "/etc"\n' "$v" > config.h
inc="-I. -Igst-libs -I/usr/include/gstreamer-1.0 -I/usr/lib64/gstreamer-1.0/include -I/usr/include/glib-2.0 -I/usr/lib64/glib-2.0/include -I/usr/include/orc-0.4 -I/usr/include/droidmedia"
gcc -shared -fPIC -O2 -DHAVE_CONFIG_H -DGST_USE_UNSTABLE_API -DSYSCONFDIR='"/etc"' $inc \
  gst-libs/gst/droid/*.c /usr/share/droidmedia/hybris.c \
  -Wl,-soname,libgstdroid-1.0.so.0 -o libgstdroid-1.0.so \
  -L/usr/lib64 -lgstreamer-1.0 -lgstbase-1.0 -lgstcodecparsers-1.0 -lgstvideo-1.0 -lgstallocators-1.0 -lgstnemointerfaces-1.0 -lgstnemometa-1.0 -lgobject-2.0 -lglib-2.0 -lEGL -ldl 2>&1 | tail -20
ls -l libgstdroid-1.0.so
