#!/usr/bin/env bash

set -xeuo pipefail

# Build safety: keep the packages that matter most exactly as the base image
# ships them, so a dnf transaction later in this build can't swap them out:
# - the kernel: the NVIDIA kmod and the initramfs are built against it, and a
#   second kernel would break the image
# - anything the base image installed from a COPR: an EL/EPEL package with a
#   higher version could otherwise replace it. The GNOME base image installs
#   GNOME from EL itself, so this list is normally empty; it stays as a
#   safeguard in case the base image starts using a COPR.
# If a later install needs a different version, dnf fails and so does the build.
# 95-checks.sh compares against the snapshot taken here.

dnf install -y 'dnf-command(versionlock)'

# Kernel: every installed package built from the kernel source package
# (kernel, -core, -modules*, -tools, ...), whatever its subpackage names are.
mapfile -t KERNEL_PKGS < <(rpm -qa --qf '%{NAME}\t%{SOURCERPM}\n' | awk -F'\t' '$2 ~ /^kernel-[0-9]/ {print $1}' | sort -u)
test "${#KERNEL_PKGS[@]}" -gt 0

# COPR packages: the union of two independent signals:
# 1. installed packages built by any COPR (rpm vendor "Fedora Copr - user ...")
mapfile -t BY_VENDOR < <(rpm -qa --qf '%{NAME}\t%{VENDOR}\n' | awk -F'\t' '$2 ~ /^Fedora Copr/ {print $1}')
# 2. installed packages whose exact build (epoch, version, release, arch) an
#    enabled COPR repository provides. Matching on the name alone would also
#    lock EL packages the COPR happens to rebuild, and a later install that
#    pulls the COPR's newer subpackages then fails.
mapfile -t COPR_REPOS < <(dnf -q repolist --enabled | awk 'NR > 1 && $1 ~ /^copr:/ {print $1}')
BY_REPO=()
if [[ "${#COPR_REPOS[@]}" -gt 0 ]]; then
    REPO_ARGS=(--disablerepo='*')
    for repo in "${COPR_REPOS[@]}"; do REPO_ARGS+=(--enablerepo="${repo}"); done
    mapfile -t BY_REPO < <(comm -12 \
        <(dnf -q repoquery "${REPO_ARGS[@]}" --qf '%{name} %{epoch}:%{version}-%{release}.%{arch}' | sort -u) \
        <(rpm -qa --qf '%{NAME} %{EPOCHNUM}:%{VERSION}-%{RELEASE}.%{ARCH}\n' | sort -u) \
        | cut -d' ' -f1 | sort -u)
fi

# The desktop must be there: fail if the base image has no GNOME
rpm -q gnome-shell gdm

mapfile -t COPR_PKGS < <(printf '%s\n' "${BY_VENDOR[@]}" "${BY_REPO[@]}" | grep . | sort -u || true)
echo "Locking ${#KERNEL_PKGS[@]} kernel and ${#COPR_PKGS[@]} COPR packages" \
    "(by COPR vendor: ${#BY_VENDOR[@]}, in COPR repos: ${#BY_REPO[@]})"

dnf versionlock add "${KERNEL_PKGS[@]}" "${COPR_PKGS[@]}"

# dnf writes "# Added lock on <date and time>" above each lock. That comment
# changes the file in every build, and with it the image layer of all files
# that no package owns, which also holds the initramfs (~115 MB to download
# in every update). The locks themselves don't need it.
sed -i '/^# Added lock on /d' /etc/dnf/plugins/versionlock.list

rpm -q --qf '%{NAME}-%{EVR}.%{ARCH}\n' "${KERNEL_PKGS[@]}" "${COPR_PKGS[@]}" | sort -u > /tmp/locked-packages.before
cat /tmp/locked-packages.before
