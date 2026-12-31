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
    openconnect \
    NetworkManager-openconnect \
    systemd-{container,oomd}
# Not from EPEL on purpose, to keep the EPEL share small:
# - fzf, gh, neovim come from mise (etc/skel/.config/mise/config.toml): EPEL's
#   builds lag behind (neovim 0.10, fzf built with Go 1.23), mise has upstream's
# - no NetworkManager-openconnect-gnome: its auth dialog pulls in WebKitGTK
#   (~40 MB, a browser engine) from EPEL. gpvpn runs openconnect itself and
#   signs in through the normal browser; nmcli can still set up openconnect VPNs.

# Docker Sandboxes (sbx) can only open terminals from a fixed list (GNOME's
# Ptyxis is on it, and the base image normally ships it already), and it needs
# a clipboard tool for copy/paste
dnf install -y \
    ptyxis \
    wl-clipboard

# Desktop defaults Fedora Workstation has and the EL GNOME image lacks:
# - nss-mdns (EPEL): resolve .local names (printer.local, nas.local), enabled
#   in /etc/nsswitch.conf through authselect below. mDNS itself is allowed in
#   the firewall in 50-services.sh.
# - ntfs-3g, ntfsprogs (EPEL): the EL kernel has no NTFS driver (no ntfs3), so
#   without these NTFS drives and Windows partitions can't be mounted
# - NetworkManager-config-connectivity-redhat: connectivity checks against
#   static.redhat.com every 5 min, so GNOME shows captive portal logins
#   (hotel/airport Wi-Fi). It also sets net.ipv4.conf.all.rp_filter = 0,
#   which connectivity checking needs.
dnf install -y \
    nss-mdns \
    ntfs-3g \
    ntfsprogs \
    NetworkManager-config-connectivity-redhat
authselect enable-feature with-mdns4

# Homebrew isn't preinstalled (see README), but it needs these to install
# with its official installer and to build formulae. Neither gcc nor git is in
# the base image (file, which it also needs, is).
dnf install -y \
    gcc \
    git-core

# Caffeine (EPEL): a top bar toggle that keeps the screen on and stops
# auto suspend. Enabled for every user by default in
# files/system/usr/share/glib-2.0/schemas/20_almalinux-atomic.gschema.override.
dnf install -y gnome-shell-extension-caffeine

# Enable polkit rules for fingerprint sensors via fprintd
dnf install -y fprintd-pam
authselect enable-feature with-fingerprint

# Don't show the last login on each login (it makes logins slow)
authselect enable-feature with-silent-lastlog
