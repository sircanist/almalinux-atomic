#!/usr/bin/env bash

set -xeuo pipefail

# Rebuild the initramfs where bootc expects it (/usr/lib/modules/$KVER), after
# everything that changes its contents is installed: the NVIDIA driver
# (20-nvidia.sh) with its modprobe.d and dracut.conf.d files. Package scripts
# like the NVIDIA kmod's %posttrans write to /boot instead, which a bootc image
# doesn't use (cleanup.sh empties it).
KVER="$(rpm -q --qf '%{VERSION}-%{RELEASE}.%{ARCH}' kernel-core)"
dracut --no-hostonly --kver "${KVER}" --reproducible --zstd -v --add ostree -f "/usr/lib/modules/${KVER}/initramfs.img"
