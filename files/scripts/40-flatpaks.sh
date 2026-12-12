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
org.mozilla.firefox
org.mozilla.Thunderbird
org.videolan.VLC
LIST

# Firefox: the Flathub flatpak, which Mozilla publishes on release day, instead
# of the base image's RPM (EL ships the ESR). Nothing depends on the RPM.
# flatpak-system-update.timer (50-services.sh) keeps it current.
# The GNOME dash points at the flatpak's launcher
# (files/system/usr/share/glib-2.0/schemas/20_almalinux-atomic.gschema.override).
dnf remove -y firefox
glib-compile-schemas /usr/share/glib-2.0/schemas

cat "${INSTALL_LIST}"
