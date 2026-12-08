#!/usr/bin/env bash
# Build the Bluetooth modules, signed with our kernel's key (run in the sfkernel VM after build.sh).
set -euo pipefail
src="$HOME/linux"; out="$HOME/out"
export ARCH=arm64 LLVM=-17 LLVM_IAS=1 LOCALVERSION=-android14-11-luneos-ram
"$src/scripts/config" --file "$out/.config" --module BT_HCIVHCI
make -C "$src" O="$out" olddefconfig >/dev/null
mods="net/rfkill/rfkill.ko net/bluetooth/bluetooth.ko net/bluetooth/rfcomm/rfcomm.ko net/bluetooth/hidp/hidp.ko drivers/bluetooth/hci_vhci.ko"
make -C "$src" O="$out" -j "$(nproc)" $mods 2>&1 | tail -15
mkdir -p /mnt/kbuild/bt
for m in $mods; do
  "$out/scripts/sign-file" sha1 "$out/certs/signing_key.pem" "$out/certs/signing_key.x509" "$out/$m"
  cp "$out/$m" /mnt/kbuild/bt/
done
"$src/scripts/config" --file "$out/.config" --disable BT_HCIVHCI
ls -l /mnt/kbuild/bt
