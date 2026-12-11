#!/usr/bin/env bash

set -xeuo pipefail

# systemd-oomd: kills runaway processes before memory pressure freezes the
# desktop. EL10's systemd-oomd package ships the Fedora defaults
# (oomd.conf.d and per-slice ManagedOOMMemoryPressure), it only needs enabling.
systemctl enable systemd-oomd.service

# systemd-resolved: EL10 drops it from the presets, so enable it explicitly.
# NetworkManager only sends DNS to it once /etc/resolv.conf points to its stub
# (or NM is configured with dns=systemd-resolved): that switch is not made here.
systemctl enable systemd-resolved.service

# No SSH server on a desktop by default. Enable it with
# `sudo systemctl enable --now sshd` when needed.
systemctl disable sshd.service

# Update containers that have the io.containers.autoupdate label, for every user
systemctl --global enable podman-auto-update.timer

# Homebrew: brew-setup unpacks it to /home/linuxbrew on first boot, the timers
# keep it and its packages up to date
systemctl enable brew-setup.service brew-update.timer brew-upgrade.timer

# All of these are checked in 95-checks.sh
