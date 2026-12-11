#!/usr/bin/env bash

set -xeuo pipefail

# Utilities and tools, from EL/EPEL (EPEL and CRB are enabled by the base image)
dnf install -y \
    htop \
    ncdu \
    powertop \
    fastfetch \
    jetbrains-mono-fonts-all \
    distrobox \
    buildah \
    systemd-{resolved,container,oomd}

# Enable polkit rules for fingerprint sensors via fprintd
# (cosmic-greeter in the base image already pulls in fprintd-pam)
authselect enable-feature with-fingerprint
