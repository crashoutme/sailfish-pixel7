#!/usr/bin/python3
# Load the Mali GPU driver before Android does, using our patched mali_kbase.ko
# (see patch-mali.py). Its dependencies come unchanged from the stock partition.
import ctypes, errno, os

libc = ctypes.CDLL(None, use_errno=True)
SYS_finit_module = 273  # aarch64
stock = "/android/vendor_dlkm/lib/modules"

def load(path):
    fd = os.open(path, os.O_RDONLY | os.O_CLOEXEC)
    rc = libc.syscall(SYS_finit_module, fd, b"", 0)
    err = ctypes.get_errno()
    os.close(fd)
    if rc and err != errno.EEXIST:
        raise SystemExit("%s: %s" % (path, os.strerror(err)))
    return not rc

for line in open(stock + "/modules.dep"):
    target, deps = line.split(":", 1)
    if os.path.basename(target) == "mali_kbase.ko":
        for dep in reversed(deps.split()):
            load("%s/%s" % (stock, os.path.basename(dep)))
        if not load("/usr/local/share/sfos-ram/mali_kbase.ko"):
            raise SystemExit("mali_kbase was already loaded, patch not active")
        print("patched mali_kbase loaded")
