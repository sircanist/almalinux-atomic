#!/usr/bin/env bash

set -xeuo pipefail

# Multimedia codecs, EL/EPEL only (same list as AlmaLinux Atomic Workstation).
# The COSMIC COPR also ships libcamera; its newer subpackages would need a
# libcamera that 00-versionlock.sh holds at the base image's build, so keep
# COPR repos out of this transaction.
dnf -y install --disablerepo='copr:*' \
    @multimedia \
    libcamera{,-{v4l2,gstreamer,tools}} \
    gstreamer1-plugins-{base,bad-free-libs} \
    lame{,-libs} \
    libjxl
