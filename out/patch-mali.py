#!/usr/bin/env python3
# Fix a stock Mali driver crash: gpu_dvfs_kctx_init() looks up the caller by its
# global process id inside the caller's PID namespace, so any sandboxed program
# that opens the GPU gets NULL and panics the kernel. Use "current" instead.
import struct, sys
src, dst = sys.argv[1], sys.argv[2]
data = bytearray(open(src, "rb").read())
TEXT = 0x3edd0  # file offset of .text in the stock panther mali_kbase.ko
for addr, old, new in (
    (0x6e290, 0xb9400120, 0x14000005),  # b 0x6e2a4 (skip find_get_pid/get_pid_task)
    (0x6e2a4, 0xaa0003e8, 0xd5384108),  # mrs x8, sp_el0  (current task)
    (0x6e2a8, 0x91010000, 0xf9441d09),  # ldr x9, [x8, #0x838]  (task->cred)
    (0x6e2ac, 0xf9441d09, 0xb9400537),  # ldr w23, [x9, #4]     (cred->uid)
    (0x6e2b0, 0xb9400537, 0x14000016),  # b 0x6e308 (no references to drop)
    # 0x6e2b4 must stay untouched: the kernel rewrites it at load (LSE alternative).
):
    found = struct.unpack_from("<I", data, TEXT + addr)[0]
    if found != old:
        sys.exit("unexpected instruction at %#x: %#x" % (addr, found))
    struct.pack_into("<I", data, TEXT + addr, new)
open(dst, "wb").write(data)
