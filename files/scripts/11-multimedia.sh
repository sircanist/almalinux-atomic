#!/usr/bin/env bash

set -xeuo pipefail

# Multimedia codecs, EL/EPEL only (based on AlmaLinux Atomic Workstation's list,
# minus what the base image already has: libcamera,
# gstreamer1-plugins-{base,bad-free-libs}, lame-libs, libjxl).
# COPR repos are off (01-disable-copr.sh), so the codecs match the EL libcamera
# the base image ships, not the COSMIC COPR's newer rebuild.
dnf -y install \
    @multimedia \
    libcamera-{v4l2,gstreamer,tools} \
    lame
