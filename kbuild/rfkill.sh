#!/usr/bin/env bash
# Build rfkill.ko signed with our kernel's own key (run in the sfkernel VM after build.sh).
set -euo pipefail
src="$HOME/linux"; out="$HOME/out"
export ARCH=arm64 LLVM=-17 LLVM_IAS=1 LOCALVERSION=-android14-11-luneos-ram
git -C "$src" checkout -q -- net/rfkill/core.c
python3 /mnt/kbuild/rfkill-pixel7.py "$src/net/rfkill/core.c"
git -C "$src" diff --stat -- net/rfkill/core.c
sed -n '/static ssize_t rfkill_fop_write/,/^}/p' "$src/net/rfkill/core.c" | grep -B6 -A4 nitrous
make -C "$src" O="$out" -j "$(nproc)" net/rfkill/rfkill.ko 2>&1 | tail -4
"$out/scripts/sign-file" sha1 "$out/certs/signing_key.pem" "$out/certs/signing_key.x509" "$out/net/rfkill/rfkill.ko"
cp "$out/net/rfkill/rfkill.ko" /mnt/kbuild/
git -C "$src" checkout -q -- net/rfkill/core.c
