#!/usr/bin/env bash

set -xeuo pipefail

# System flatpaks, installed from Flathub by the base image's
# system-flatpak-setup.timer 30s after every boot. Anything on this list that a
# user removes is installed again on the next boot, so keep it short.
INSTALL_LIST=/etc/flatpak/default-flatpaks/system/install

cat << 'LIST' >> "${INSTALL_LIST}"
com.github.tchx84.Flatseal
io.github.flattool.Warehouse
io.github.dvlv.boxbuddyrs
org.mozilla.Thunderbird
org.videolan.VLC
LIST

# No browser flatpak: Firefox comes as an RPM with the GNOME base image
# (checked in 95-checks.sh).

cat "${INSTALL_LIST}"
