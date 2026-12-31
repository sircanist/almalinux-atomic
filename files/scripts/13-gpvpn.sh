#!/usr/bin/env bash

set -xeuo pipefail

# gpvpn: GlobalProtect VPN with SAML login in the browser, on top of
# openconnect (EPEL, 10-base.sh). From https://github.com/sircanist/gpvpn,
# pinned to a commit: git checks the content against the hash. Dependabot
# doesn't see this pin, so bump it by hand.
# No VPN address is in the image: each user runs `gpvpn setup` once.
GPVPN_COMMIT=4e2a51dff683cd33c01ed9f1338dd741069a7c31

SRC="$(mktemp -d)"
trap 'rm -rf "${SRC}"' EXIT
git -C "${SRC}" init -q
git -C "${SRC}" fetch -q --depth 1 https://github.com/sircanist/gpvpn "${GPVPN_COMMIT}"
git -C "${SRC}" checkout -q FETCH_HEAD
"${SRC}/install-system.sh"
