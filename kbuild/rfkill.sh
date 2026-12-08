#!/usr/bin/env bash
# Build rfkill.ko signed with our kernel's own key (run in the sfkernel VM after build.sh).
set -euo pipefail
src="$HOME/linux"; out="$HOME/out"
export ARCH=arm64 LLVM=-17 LLVM_IAS=1 LOCALVERSION=-android14-11-luneos-ram
make -C "$src" O="$out" -j "$(nproc)" net/rfkill/rfkill.ko 2>&1 | tail -8
"$out/scripts/sign-file" sha1 "$out/certs/signing_key.pem" "$out/certs/signing_key.x509" "$out/net/rfkill/rfkill.ko"
cp "$out/net/rfkill/rfkill.ko" /mnt/kbuild/
