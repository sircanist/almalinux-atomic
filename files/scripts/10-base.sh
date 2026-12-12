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
    fzf \
    gh \
    neovim \
    systemd-{container,oomd}

# Docker Sandboxes (sbx) can only open terminals from a fixed list (GNOME's
# Ptyxis is on it, and the base image normally ships it already), and it needs
# a clipboard tool for copy/paste
dnf install -y \
    ptyxis \
    wl-clipboard

# Homebrew isn't preinstalled (see README), but it needs these to install
# with its official installer and to build formulae. Neither gcc nor git is in
# the base image (file, which it also needs, is).
dnf install -y \
    gcc \
    git-core

# Enable polkit rules for fingerprint sensors via fprintd
dnf install -y fprintd-pam
authselect enable-feature with-fingerprint

# Don't show the last login on each login (it makes logins slow)
authselect enable-feature with-silent-lastlog
