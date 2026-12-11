#!/usr/bin/env bash

set -xeuo pipefail

# Multimedia codecs, EL/EPEL only (based on AlmaLinux Atomic Workstation's list,
# minus what the base image already has: libcamera,
# gstreamer1-plugins-{base,bad-free-libs}, lame-libs, libjxl).
# The COSMIC COPR also rebuilds libcamera at a newer version; keep COPR repos
# out of this transaction so the codecs match the EL libcamera the base image
# ships instead of pulling the COPR's build in.
dnf -y install --disablerepo='copr:*' \
    @multimedia \
    libcamera-{v4l2,gstreamer,tools} \
    lame
