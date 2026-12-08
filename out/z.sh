#!/bin/bash
exec chroot /build/sdk zypper -n --reposd-dir /build-repos --root /rootfs --no-gpg-checks "$@"
