#!/usr/bin/env bash
set -euo pipefail
src="$HOME/linux"; out="$HOME/out"
[ -d "$src" ] || { git clone -q --no-checkout /mnt/kernel-source.git "$src"; git -C "$src" checkout -q 87c0a9ca734b0d9adb40283aea035ada95a67a90; }
git -C "$src" checkout -q -- include/linux/sched.h
patch -d "$src" -p1 < /mnt/kbuild/sysvipc-kmi-preserve.patch
mkdir -p "$out"
cp /mnt/kbuild/abi_symbollist.raw "$src/"
cp /mnt/kbuild/shipped.config "$out/.config"
cp /mnt/kbuild/luneos-ram.cpio.gz "$out/"
"$src/scripts/config" --file "$out/.config" --set-str INITRAMFS_SOURCE "$out/luneos-ram.cpio.gz" --enable INITRAMFS_FORCE --enable SYSVIPC
export ARCH=arm64 LLVM=-17 LLVM_IAS=1 LOCALVERSION=-android14-11-luneos-ram
export KBUILD_BUILD_USER=luneos KBUILD_BUILD_HOST=local-builder KBUILD_BUILD_TIMESTAMP='Thu Jan  1 00:00:00 UTC 1970' KBUILD_BUILD_VERSION=1
make -C "$src" O="$out" olddefconfig >/dev/null
grep -E '^CONFIG_(SYSVIPC|IPC_NS|INITRAMFS_FORCE|CFI_CLANG|MODVERSIONS|ANDROID_KABI_RESERVE)=' "$out/.config"
make -C "$src" O="$out" -j "$(nproc)" Image.lz4
cp "$out/arch/arm64/boot/Image" "$out/arch/arm64/boot/Image.lz4" "$out/System.map" "$out/.config" /mnt/kbuild/
for c in "$out/Module.symvers" "$out/vmlinux.symvers"; do [ -s "$c" ] && { cp "$c" /mnt/kbuild/Module.symvers; break; }; done
