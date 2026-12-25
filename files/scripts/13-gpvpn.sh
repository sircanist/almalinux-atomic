#!/usr/bin/env bash

set -xeuo pipefail

# gpvpn: GlobalProtect VPN with SAML login in the browser, on top of
# openconnect (EPEL, 10-base.sh). From https://github.com/sircanist/gpvpn,
# pinned to a commit: git checks the content against the hash. Dependabot
# doesn't see this pin, so bump it by hand.
# No VPN address is in the image. At login, users without a
# ~/.config/gpvpn.json are offered setup once (etc/xdg/autostart/
# gpvpn-first-login.desktop); 'gpvpn setup' does the same by hand.
GPVPN_COMMIT=666c6c03c0d969e35599e0c780649b7850fa15f5

SRC="$(mktemp -d)"
trap 'rm -rf "${SRC}"' EXIT
git -C "${SRC}" init -q
git -C "${SRC}" fetch -q --depth 1 https://github.com/sircanist/gpvpn "${GPVPN_COMMIT}"
git -C "${SRC}" checkout -q FETCH_HEAD
"${SRC}/install-system.sh"
