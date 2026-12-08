#!/usr/bin/python3
# Load the Pixel 7 Wi-Fi driver from the stock vendor_dlkm partition (the image has no insmod).
import ctypes, errno, os

libc = ctypes.CDLL(None, use_errno=True)
SYS_finit_module = 273  # aarch64
# nitrous (Bluetooth power) goes before Wi-Fi, as on stock: both want netlink protocol 31,
# and only nitrous fails to start without it.
for name in ("rfkill", "nitrous", "cfg80211", "bcmdhd4389"):
    # rfkill is a GKI module: it must be signed with our kernel's key, so use our own build.
    path = "/usr/local/share/sfos-ram/rfkill.ko" if name == "rfkill" else "/android/vendor_dlkm/lib/modules/%s.ko" % name
    fd = os.open(path, os.O_RDONLY | os.O_CLOEXEC)
    rc = libc.syscall(SYS_finit_module, fd, b"", 0)
    err = ctypes.get_errno()
    os.close(fd)
    if rc and err != errno.EEXIST:
        if name == "nitrous":
            print(name, "failed:", os.strerror(err), flush=True)  # keep Wi-Fi
            continue
        raise SystemExit("%s: %s" % (name, os.strerror(err)))
    print(name, "loaded", flush=True)
