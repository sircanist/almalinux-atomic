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
    btrfs-progs \
    fzf \
    systemd-{resolved,container,oomd}

# Homebrew (see Dockerfile) builds formulae with gcc and updates itself with
# git. Neither is in the base image.
dnf install -y \
    gcc \
    git-core \
    file

# Enable polkit rules for fingerprint sensors via fprintd
# (cosmic-greeter in the base image already pulls in fprintd-pam)
authselect enable-feature with-fingerprint

# Don't show the last login on each login (it makes logins slow)
authselect enable-feature with-silent-lastlog
