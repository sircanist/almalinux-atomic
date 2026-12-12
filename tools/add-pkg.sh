#!/usr/bin/env bash
# Add an EL/EPEL package to the image: the install list in 10-base.sh, the
# package checks in 95-checks.sh and the README's tool list.
#
# Usage: tools/add-pkg.sh <package> [README description]
#   (or: make add-pkg PKG=<package> [DESC="<README description>"])
#
# The package is looked up with this machine's dnf first, whose repos match the
# image's (EL, EPEL, CRB). Set SKIP_CHECK=1 to skip that.

set -euo pipefail

PKG="${1:-}"
DESC="${2:-}"
DESC="${DESC:-${PKG}}"

if [[ -z "${PKG}" ]]; then
    echo "usage: make add-pkg PKG=<package> [DESC=\"<README description>\"]" >&2
    exit 2
fi
if [[ ! "${PKG}" =~ ^[A-Za-z0-9][A-Za-z0-9._+-]*$ ]]; then
    echo "error: '${PKG}' doesn't look like a package name" >&2
    exit 2
fi

cd "$(dirname "$0")/.."
BASE=files/scripts/10-base.sh
CHECKS=files/scripts/95-checks.sh
README=README.md

if grep -qE "^[[:space:]]+${PKG//+/\\+}( \\\\)?$" "${BASE}"; then
    echo "error: ${PKG} is already installed in ${BASE}" >&2
    exit 1
fi

if [[ "${SKIP_CHECK:-0}" != 1 ]]; then
    echo "Looking up ${PKG} in the enabled repos..."
    FOUND="$(dnf -q repoquery --latest-limit 1 --qf '%{name} %{version}-%{release} (%{repoid})\n' "${PKG}" 2>/dev/null | grep "^${PKG} " || true)"
    if [[ -z "${FOUND}" ]]; then
        echo "error: no package named ${PKG} in the enabled repos (SKIP_CHECK=1 to add it anyway)" >&2
        exit 1
    fi
    echo "Found: ${FOUND}"
fi

# Each edit goes to a temporary file first, so nothing changes unless every
# anchor below is found.
TMP="$(mktemp -d)"
trap 'rm -rf "${TMP}"' EXIT

# 10-base.sh: in the first dnf install list, before systemd-{container,oomd}
awk -v pkg="${PKG}" '
    !done && /^    systemd-\{container,oomd\}$/ { print "    " pkg " \\"; done = 1 }
    { print }
    END { exit !done }
' "${BASE}" > "${TMP}/base" || { echo "error: couldn't find where to add it in ${BASE}" >&2; exit 1; }

# 95-checks.sh: at the end of the package list after "=== Packages"
awk -v pkg="${PKG}" '
    /=== Packages/ { inpkgs = 1 }
    inpkgs && !done && /; do$/ { sub(/; do$/, " " pkg "; do"); done = 1 }
    { print }
    END { exit !done }
' "${CHECKS}" > "${TMP}/checks" || { echo "error: couldn't find the package list in ${CHECKS}" >&2; exit 1; }

# README: the tools line, before its "; gcc and git for Homebrew" part
awk -v desc="${DESC}" '
    !done && /^- distrobox, / {
        i = index($0, ";")
        if (i) $0 = substr($0, 1, i - 1) ", " desc substr($0, i)
        else $0 = $0 ", " desc
        done = 1
    }
    { print }
    END { exit !done }
' "${README}" > "${TMP}/readme" || { echo "error: couldn't find the tools line in ${README}" >&2; exit 1; }

cat "${TMP}/base" > "${BASE}"
cat "${TMP}/checks" > "${CHECKS}"
cat "${TMP}/readme" > "${README}"

echo
git --no-pager diff -- "${BASE}" "${CHECKS}" "${README}"
echo
echo "Added ${PKG}. Review the diff, then commit, push and open a PR."
