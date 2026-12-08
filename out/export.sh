#!/bin/bash
set -euo pipefail
R=/build/rootfs
chroot $R /sbin/ldconfig
for b in /usr/bin/lipstick /usr/sbin/sshd /usr/lib/systemd/systemd; do echo "$b missing libs: $(chroot $R ldd $b | grep -c 'not found' || true)"; done
chroot $R rpm -Va --nofiles --nodigest 2>&1 | head -5
mkdir -p /build/pack
tar --numeric-owner --one-file-system -C $R --exclude=./home/.zypp-cache --exclude='./dev/*' --exclude='./proc/*' --exclude='./sys/*' -czf /mnt/out/sailfish-5.1.0.11-aarch64-rootfs.tar.gz .
cd /mnt/out && sha256sum sailfish-*.tar.gz > rootfs.sha256 && ls -lh sailfish-*.tar.gz && cat rootfs.sha256
du -sh --exclude=.zypp-cache $R
