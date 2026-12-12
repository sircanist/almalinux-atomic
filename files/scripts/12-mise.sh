#!/usr/bin/env bash

set -xeuo pipefail

# mise (polyglot tool manager), from its own signed RPM repo: it isn't in
# EL/EPEL. The repo file and key ship in files/system (etc/yum.repos.d/mise.repo,
# etc/pki/rpm-gpg/RPM-GPG-KEY-mise), with the repo disabled; enable it only for
# this install. mise updates with the image, not with `mise self-update`.
# New users get a mise config and shell activation from /etc/skel, and
# mise-upgrade.timer (50-services.sh) keeps their tools current.
dnf install -y --enablerepo=mise mise
