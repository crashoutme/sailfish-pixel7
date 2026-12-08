#!/bin/bash
set -euo pipefail
if mount | grep -q ' /build/'; then echo "mounts still under /build"; exit 1; fi
rm -rf /build/rootfs
bash /mnt/out/setup.sh >/dev/null
bash /mnt/out/z.sh install filesystem setup glibc busybox busybox-symlinks-bash busybox-symlinks-coreutils > /mnt/out/install-base.log 2>&1 || echo base-exit=$?
ls -l /build/rootfs/bin/sh || echo no-sh
bash /mnt/out/z.sh install patterns-sailfish-core patterns-sailfish-ui patterns-sailfish-core-device openssh-server > /mnt/out/install.log 2>&1 && echo exit=0 || echo exit=$?
echo "packages: $(chroot /build/rootfs rpm -qa | wc -l)"
