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

# Fail the build if they aren't enabled
for unit in systemd-oomd.service systemd-resolved.service; do
    test "$(systemctl is-enabled "${unit}")" = enabled
done
