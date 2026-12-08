# Graphics environment for libhybris on the Pixel 7. Source this.
for n in binder hwbinder vndbinder; do [ -e /dev/$n ] || ln -s /dev/binderfs/$n /dev/$n; done
# The vendor GPU driver needs newer copies of two libraries than the Halium image has.
for l in libc++.so libdmabufheap.so; do
    grep -q " /android/system/lib64/$l " /proc/mounts || grep -q "/lib64/$l " /proc/mounts || mount --bind /android/vendor/lib64/$l /android/system/lib64/$l
done
export HYBRIS_LD_LIBRARY_PATH=/system/lib64:/vendor/lib64:/odm/lib64:/vendor/lib64/hw:/vendor/lib64/egl
export LD_PRELOAD=/opt/ramadb/tls-padding.so
export EGL_PLATFORM=hwcomposer
