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
com.google.Chrome
org.videolan.VLC
LIST

# Only add the Firefox flatpak when the image has no Firefox RPM, so there
# aren't two Firefoxes.
if ! rpm -q firefox; then
    echo "org.mozilla.firefox" >> "${INSTALL_LIST}"
fi

cat "${INSTALL_LIST}"
