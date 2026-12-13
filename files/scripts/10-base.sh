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

# Lomotion: one-handed workspace switching with CapsLock (CapsLock + A/S switch
# workspaces, D/F move the window, E switches windows, Z fullscreen, Q close).
# Not packaged anywhere, so the zip is taken from the upstream repo at a pinned
# commit and checked against its sha256. To update: pick a newer commit of
# https://github.com/lorens-osman-dev/lomotion and put its lomotion.zip hash here.
# Enabled for every user by default in
# files/system/usr/share/glib-2.0/schemas/20_almalinux-atomic.gschema.override.
LOMOTION_COMMIT=080ddda18449e4ed8ade96d81954a0ac806534cf
LOMOTION_SHA256=303ec33582e1c23d0d1cd59721a0c6324387d5f7d87be410f21ae82ccd3a7894
LOMOTION_UUID=lomotion@lorens.com
LOMOTION_DIR="/usr/share/gnome-shell/extensions/${LOMOTION_UUID}"
dnf install -y unzip
curl -fsSL --retry 3 -o /tmp/lomotion.zip \
    "https://raw.githubusercontent.com/lorens-osman-dev/lomotion/${LOMOTION_COMMIT}/lomotion.zip"
echo "${LOMOTION_SHA256}  /tmp/lomotion.zip" | sha256sum -c -
mkdir -p "${LOMOTION_DIR}"
unzip -o /tmp/lomotion.zip -d "${LOMOTION_DIR}"
rm -f /tmp/lomotion.zip
grep -q "\"uuid\": \"${LOMOTION_UUID}\"" "${LOMOTION_DIR}/metadata.json"
chmod -R u=rwX,go=rX "${LOMOTION_DIR}"

# Enable polkit rules for fingerprint sensors via fprintd
dnf install -y fprintd-pam
authselect enable-feature with-fingerprint

# Don't show the last login on each login (it makes logins slow)
authselect enable-feature with-silent-lastlog
