#!/usr/bin/env bash

set -xeuo pipefail

# Trust COPR repositories only for what the base image installed from them (the
# COSMIC desktop, version-locked in 00-versionlock.sh, which reads the enabled
# COPR repos and so has to run first). Turn them off for the rest of this build,
# so nothing this image adds comes from a COPR (they also rebuild EL packages
# like libcamera at newer versions), and on installed systems. COSMIC updates
# come with the base image, not from the COPR.
# To install from one on purpose: dnf --enablerepo='copr:*' ...
# Checked in 95-checks.sh.

mapfile -t COPR_REPOS < <(dnf -q repolist --enabled | awk 'NR > 1 && $1 ~ /^copr:/ {print $1}')
if [[ "${#COPR_REPOS[@]}" -gt 0 ]]; then
    dnf config-manager --set-disabled "${COPR_REPOS[@]}"
fi
dnf -q repolist --enabled
