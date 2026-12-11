#!/usr/bin/env bash

set -xeuo pipefail

# systemd-oomd: kills runaway processes before memory pressure freezes the
# desktop. EL10's systemd-oomd package ships the Fedora defaults
# (oomd.conf.d and per-slice ManagedOOMMemoryPressure), it only needs enabling.
systemctl enable systemd-oomd.service

# No SSH server on a desktop by default. Enable it with
# `sudo systemctl enable --now sshd` when needed.
systemctl disable sshd.service

# Update containers that have the io.containers.autoupdate label, for every user
systemctl --global enable podman-auto-update.timer

# All of these are checked in 95-checks.sh
