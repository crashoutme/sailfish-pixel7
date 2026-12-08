#!/usr/bin/python3
# Load the Pixel 7 Bluetooth modules. The GKI ones must be signed with our kernel's key;
# nitrous (the chip's power and wake driver) comes from the stock vendor_dlkm partition.
import ctypes, errno, os

libc = ctypes.CDLL(None, use_errno=True)
SYS_finit_module = 273  # aarch64
OURS = "/usr/local/share/sfos-ram/bt/%s.ko"
for name, path in [("rfkill", "/usr/local/share/sfos-ram/rfkill.ko")] + [(n, OURS % n) for n in ("bluetooth", "rfcomm", "hidp", "hci_vhci")] + [
        ("nitrous", "/android/vendor_dlkm/lib/modules/nitrous.ko")]:
    fd = os.open(path, os.O_RDONLY | os.O_CLOEXEC)
    rc = libc.syscall(SYS_finit_module, fd, b"", 0)
    err = ctypes.get_errno()
    os.close(fd)
    if rc and err != errno.EEXIST:
        raise SystemExit("%s: %s" % (name, os.strerror(err)))
    print(name, "loaded", flush=True)

# Android's Bluetooth service runs as uid/gid 1002 and switches the chip on through these
# files; stock init.rc hands them over, nothing does here.
import glob
for path in (glob.glob("/sys/class/rfkill/rfkill*/state") +
             glob.glob("/proc/bluetooth/sleep/*")):
    if path.startswith("/sys"):
        with open(path.replace("/state", "/type")) as f:
            if f.read().strip() != "bluetooth":
                continue
    os.chown(path, 1002, 1002)
    os.chmod(path, 0o660)
