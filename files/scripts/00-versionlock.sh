#!/usr/bin/env bash

set -xeuo pipefail

# Build safety: keep the packages that matter most exactly as the base image
# ships them, so a dnf transaction later in this build can't swap them out:
# - the kernel: the NVIDIA kmod and the initramfs are built against it, and a
#   second kernel would break the image
# - COSMIC from the ligenix/enterprise-cosmic COPR: an EL/EPEL package with a
#   higher version could otherwise replace a COPR build
# If a later install needs a different version, dnf fails and so does the build.
# 95-checks.sh compares against the snapshot taken here.

dnf install -y 'dnf-command(versionlock)'

KERNEL_PKGS=(kernel kernel-core kernel-modules kernel-modules-core kernel-modules-extra)
mapfile -t COPR_PKGS < <(rpm -qa --qf '%{NAME}\t%{VENDOR}\n' | awk -F'\t' '$2 ~ /^Fedora Copr - user ligenix/ {print $1}' | sort -u)

# Fail if the base image no longer has COSMIC from the COPR: this script (and
# the checks) would then need a look.
test "${#COPR_PKGS[@]}" -gt 0

mapfile -t INSTALLED_KERNEL_PKGS < <(rpm -q --qf '%{NAME}\n' "${KERNEL_PKGS[@]}" 2>/dev/null | grep -v 'not installed' || true)

dnf versionlock add "${INSTALLED_KERNEL_PKGS[@]}" "${COPR_PKGS[@]}"

rpm -q --qf '%{NAME}-%{EVR}.%{ARCH}\n' "${INSTALLED_KERNEL_PKGS[@]}" "${COPR_PKGS[@]}" | sort > /tmp/locked-packages.before
cat /tmp/locked-packages.before
