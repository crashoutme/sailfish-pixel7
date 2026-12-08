#!/usr/bin/env bash
# Relink the kernel with the installed-system initramfs (run in sfkernel after ../build.sh).
set -euo pipefail
src="$HOME/linux"; out="$HOME/out"; P=/mnt/kbuild/persist
export ARCH=arm64 LLVM=-17 LLVM_IAS=1 LOCALVERSION=-android14-11-luneos-ram
export KBUILD_BUILD_USER=luneos KBUILD_BUILD_HOST=local-builder KBUILD_BUILD_TIMESTAMP='Thu Jan  1 00:00:00 UTC 1970' KBUILD_BUILD_VERSION=1
w=$(mktemp -d); cd "$w"
gzip -dc /mnt/kbuild/luneos-ram.cpio.gz | sudo cpio -idm --quiet
sudo cp "$P/ram-boot.sh" ram-boot.sh
sudo find . | sudo cpio -o -H newc --quiet | gzip -9n > "$P/luneos-ram.cpio.gz"
cp "$P/luneos-ram.cpio.gz" "$out/persist.cpio.gz"
"$src/scripts/config" --file "$out/.config" --set-str INITRAMFS_SOURCE "$out/persist.cpio.gz"
make -C "$src" O="$out" -j "$(nproc)" Image.lz4 2>&1 | tail -3
cp "$out/arch/arm64/boot/Image" "$out/arch/arm64/boot/Image.lz4" "$P/"
grep -q "$(sha256sum "$out/vmlinux.symvers" | cut -d' ' -f1)" <(sha256sum /mnt/kbuild/Module.symvers) && echo symbols-unchanged || echo SYMBOLS-CHANGED
"$src/scripts/config" --file "$out/.config" --set-str INITRAMFS_SOURCE "$out/luneos-ram.cpio.gz"
