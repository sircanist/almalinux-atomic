#!/usr/bin/env bash

set -xeuo pipefail

# NVIDIA driver from AlmaLinux's own NVIDIA repo
# (https://wiki.almalinux.org/documentation/nvidia.html):
# - nvidia-open-kmod: NVIDIA's open kernel modules, prebuilt by AlmaLinux for
#   the EL10 kernel and signed with AlmaLinux's Secure Boot key, so no DKMS
#   and no MOK enrollment
# - userspace, CUDA libraries and the container toolkit: NVIDIA's own RPMs,
#   redistributed by AlmaLinux in the same repo
# Open modules only support Turing (GTX 16xx / RTX 20xx) and newer GPUs.

dnf install -y almalinux-release-nvidia-driver

dnf install -y \
    nvidia-open-kmod \
    nvidia-driver \
    nvidia-driver-cuda \
    nvidia-container-toolkit

# Build safety: turn the repo off again so no later dnf call in this build
# installs from it by accident. The weekly update check in build.yml enables
# it explicitly to look for driver updates.
dnf config-manager --set-disabled almalinux-nvidia

# Use the NVIDIA driver, not nouveau, from the initramfs on
tee /usr/lib/modprobe.d/00-nouveau-blacklist.conf <<'CONF'
blacklist nouveau
options nouveau modeset=0
CONF

tee /usr/lib/bootc/kargs.d/00-nvidia.toml <<'CONF'
kargs = ["rd.driver.blacklist=nouveau", "modprobe.blacklist=nouveau", "nvidia-drm.modeset=1"]
CONF

# Make sure the module index of the image's kernel includes the NVIDIA modules
# (the kmod is kABI-tracking: built for an EL10 kernel, linked in via
# weak-updates when it was built for another one of the same minor release)
KVER="$(rpm -q --qf '%{VERSION}-%{RELEASE}.%{ARCH}' kernel-core)"
depmod -a "${KVER}"
modinfo -k "${KVER}" nvidia

# Container toolkit: keep the CDI spec (/var/run/cdi/nvidia.yaml) up to date,
# so containers can use the GPU with `--device nvidia.com/gpu=all`.
# Presets aren't applied in an image build, so enable the units explicitly.
systemctl enable nvidia-cdi-refresh.path nvidia-cdi-refresh.service

# The kmod's %posttrans regenerates initramfs images in /boot, which isn't
# used in a bootc image (cleanup.sh empties it). 30-hibernate.sh rebuilds the
# initramfs where bootc expects it, after all the driver files are in place.
