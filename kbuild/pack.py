import struct, sys
from pathlib import Path
k=Path(__file__).resolve().parent
work=Path('/path/to/luneos-work')
kernel=(k/'Image.lz4').read_bytes(); raw=(k/'Image').read_bytes()
assert raw[56:60]==b'ARMd' and kernel[:4]==b'\x02\x21\x4c\x18'
assert (k/'luneos-ram.cpio.gz').read_bytes() in raw, 'initramfs not linked in'
prior=(work/'luneos/boot-panther-luneos.img').read_bytes()
assert prior[:8]==b'ANDROID!' and struct.unpack_from('<I',prior,40)==(4,) and struct.unpack_from('<I',prior,12)==(0,)
h=bytearray(prior[:4096]); struct.pack_into('<I',h,8,len(kernel))
out=h+kernel+bytes(-len(kernel)%4096)
assert len(out)<64*1024*1024-65536
(k/'boot-sysvipc.img').write_bytes(out)
