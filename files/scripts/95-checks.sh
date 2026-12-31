#!/usr/bin/env bash

# Build safety: checks that fail the build when the image isn't what the other
# scripts meant to make. Runs at the end of the build (before cleanup.sh) and
# again in the "Test image" job of build.yml, against the pushed image.
# Runs every check and prints all failures before failing, so one CI run shows
# everything that's wrong.

set -uo pipefail

FAILED=0

ok()   { echo "ok    $*"; }
fail() { echo "FAIL  $*"; FAILED=1; }

check() {
    local desc="$1"
    shift
    if "$@" >/dev/null 2>&1; then ok "${desc}"; else fail "${desc}"; fi
}

unit_state() {
    # unit_state [--global] <unit> <expected state>
    local scope=()
    if [[ "$1" == "--global" ]]; then scope=(--global); shift; fi
    local state
    state="$(systemctl "${scope[@]}" is-enabled "$1" 2>/dev/null || true)"
    if [[ "${state}" == "$2" ]]; then ok "${scope[*]:+${scope[*]} }$1 is $2"; else fail "${scope[*]:+${scope[*]} }$1 is '${state}', expected $2"; fi
}

echo "=== Kernel and initramfs"
mapfile -t KERNELS < <(rpm -q --qf '%{VERSION}-%{RELEASE}.%{ARCH}\n' kernel-core)
if [[ "${#KERNELS[@]}" -eq 1 ]]; then ok "exactly one kernel: ${KERNELS[0]}"; else fail "expected one kernel, found: ${KERNELS[*]}"; fi
KVER="${KERNELS[0]}"
INITRAMFS="/usr/lib/modules/${KVER}/initramfs.img"
check "initramfs exists for ${KVER}" test -s "${INITRAMFS}"
check "initramfs has the NVIDIA nouveau blacklist" bash -c "lsinitrd '${INITRAMFS}' | grep -q 'modprobe.d/00-nouveau-blacklist.conf'"
check "initramfs has no iSCSI drivers (50-omit-iscsi.conf)" bash -c "! lsinitrd '${INITRAMFS}' | grep -qE '/(bnx2i|cnic|iscsi_tcp)\.ko'"

echo "=== Version locks"
# The snapshot only exists during the build (00-versionlock.sh writes it)
if [[ -f /tmp/locked-packages.before ]]; then
    # shellcheck disable=SC2046 # one package name per word
    AFTER="$(rpm -q --qf '%{NAME}-%{EVR}.%{ARCH}\n' $(sed -E 's/-[^-]+-[^-]+$//' /tmp/locked-packages.before) | sort)"
    if diff -u /tmp/locked-packages.before <(echo "${AFTER}"); then
        ok "locked kernel (and COPR) packages unchanged by this build"
    else
        fail "locked kernel or COPR packages changed during the build (diff above)"
    fi
else
    echo "skip  no build snapshot (not running in the build)"
fi
check "GNOME desktop installed" rpm -q gnome-shell mutter gdm
check "kernel is version-locked" grep -q '^kernel-core-' /etc/dnf/plugins/versionlock.list
check "versionlock list has no build timestamps (00-versionlock.sh)" bash -c "! grep -q '^# Added lock on' /etc/dnf/plugins/versionlock.list"
check "ptyxis installed" rpm -q ptyxis

echo "=== NVIDIA"
for mod in nvidia nvidia_drm nvidia_modeset nvidia_uvm; do
    check "kernel module ${mod} resolves for ${KVER}" modinfo -k "${KVER}" -F filename "${mod}"
done
SIGNER="$(modinfo -k "${KVER}" -F signer nvidia 2>/dev/null || true)"
if [[ -n "${SIGNER}" ]]; then ok "nvidia module is signed (${SIGNER})"; else fail "nvidia module is not signed: Secure Boot would reject it"; fi
KMOD_VERSION="$(rpm -q --qf '%{VERSION}' kmod-nvidia-open 2>/dev/null || true)"
DRIVER_VERSION="$(rpm -q --qf '%{VERSION}' nvidia-driver 2>/dev/null || true)"
if [[ -n "${KMOD_VERSION}" && "${KMOD_VERSION}" == "${DRIVER_VERSION}" ]]; then
    ok "kmod-nvidia-open and nvidia-driver match (${KMOD_VERSION})"
else
    fail "kmod-nvidia-open '${KMOD_VERSION}' and nvidia-driver '${DRIVER_VERSION}' don't match"
fi
check "no DKMS NVIDIA module (would need local signing)" bash -c "! rpm -q kmod-nvidia-open-dkms kmod-nvidia-latest-dkms | grep -v 'not installed'"
check "nvidia-container-toolkit installed" rpm -q nvidia-container-toolkit
check "nouveau is blacklisted" grep -qx 'blacklist nouveau' /usr/lib/modprobe.d/00-nouveau-blacklist.conf
check "nouveau kernel arguments are set" grep -q 'rd.driver.blacklist=nouveau' /usr/lib/bootc/kargs.d/00-nvidia.toml
repo_disabled() {
    python3 -c 'import configparser, sys
c = configparser.ConfigParser()
c.read(sys.argv[1])
sys.exit(0 if c[sys.argv[2]].get("enabled", "1").strip().lower() in ("0", "false", "no") else 1)' "$@"
}
check "almalinux-nvidia repo is disabled" repo_disabled /etc/yum.repos.d/almalinux-nvidia.repo almalinux-nvidia
check "mise repo is disabled" repo_disabled /etc/yum.repos.d/mise.repo mise
check "no COPR repo is enabled (01-disable-copr.sh)" python3 -c 'import configparser, glob, sys
enabled = []
for path in glob.glob("/etc/yum.repos.d/*.repo"):
    c = configparser.ConfigParser(interpolation=None)
    c.read(path)
    enabled += [s for s in c.sections() if s.startswith("copr:") and c[s].get("enabled", "1").strip().lower() not in ("0", "false", "no")]
sys.exit(1 if enabled else 0)'

echo "=== Services"
unit_state gdm.service enabled
unit_state systemd-oomd.service enabled
unit_state sshd.service disabled
unit_state NetworkManager-wait-online.service disabled
unit_state iscsi.service masked
for unit in iscsid.socket iscsiuio.socket iscsi-starter.service iscsi-onboot.service; do
    unit_state "${unit}" disabled
done
unit_state --global podman-auto-update.timer enabled
unit_state --global distrobox-upgrade.timer enabled
unit_state --global mise-upgrade.timer enabled
unit_state flatpak-system-update.timer enabled
unit_state nvidia-cdi-refresh.path enabled

echo "=== Firewall"
check "firewall default zone is public" bash -c "firewall-offline-cmd --get-default-zone 2>/dev/null | grep -qx public"
check ".local names resolve via mDNS (nsswitch)" grep -q '^hosts:.*mdns4_minimal' /etc/nsswitch.conf
check "firewall allows mDNS (printer discovery)" bash -c "firewall-offline-cmd --zone=public --query-service=mdns 2>/dev/null | grep -qx yes"

echo "=== zram, login"
check "zram-generator installed" rpm -q zram-generator
check "zram config sets a size" grep -q '^zram-size *=' /usr/lib/systemd/zram-generator.conf
AUTHSELECT="$(authselect current 2>/dev/null || true)"
for feature in with-fingerprint with-silent-lastlog with-mdns4; do
    if grep -q -- "- ${feature}$" <<<"${AUTHSELECT}"; then ok "authselect ${feature}"; else fail "authselect ${feature} not enabled"; fi
done

echo "=== Packages"
for pkg in nss-mdns ntfs-3g ntfsprogs NetworkManager-config-connectivity-redhat \
    lame-libs libjxl libcamera gstreamer1-plugins-bad-free-libs \
    distrobox buildah btrfs-progs htop fastfetch gcc git-core \
    gnome-shell-extension-caffeine openconnect NetworkManager-openconnect; do
    check "${pkg} installed" rpm -q "${pkg}"
done
# fzf, gh, neovim come from mise, and WebKitGTK (via NetworkManager-openconnect-gnome)
# stays out (10-base.sh)
for pkg in fzf gh neovim nodejs NetworkManager-openconnect-gnome webkit2gtk4.1; do
    check "${pkg} not installed" bash -c "! rpm -q ${pkg} >/dev/null"
done
check "skeleton mise config has fzf, gh, neovim" bash -c "grep -q '^fzf = ' /etc/skel/.config/mise/config.toml && grep -q '^gh = ' /etc/skel/.config/mise/config.toml && grep -q '^neovim = ' /etc/skel/.config/mise/config.toml"
# Homebrew is installed by users with the official installer, not shipped
check "no preinstalled Homebrew tarball" test ! -e /usr/share/homebrew.tar.zst
check "no Homebrew setup or upgrade units" bash -c "! ls /usr/lib/systemd/system/brew-* 2>/dev/null | grep -q ."

echo "=== mise"
check "mise installed from its repo" bash -c "rpm -q mise && /usr/bin/mise --version"
check "skeleton has a mise config" test -s /etc/skel/.config/mise/config.toml
check "skeleton mise config waits 2 days for releases" grep -qx 'minimum_release_age = "2d"' /etc/skel/.config/mise/config.toml
check "skeleton activates mise in bash" test -s /etc/skel/.bashrc.d/mise.sh
check "skeleton .bashrc reads ~/.bashrc.d" grep -q 'bashrc.d' /etc/skel/.bashrc

echo "=== gpvpn"
check "gpvpn runs" bash -c "/usr/bin/gpvpn 2>&1 | grep -q 'gpvpn setup'"
check "gpvpn root helper installed" test -x /usr/libexec/gpvpn-root
check "gpvpn finds openconnect" test -x /usr/sbin/openconnect
for scheme in myvpn globalprotectcallback; do
    check "${scheme}: links open gpvpn" grep -q "^x-scheme-handler/${scheme}=" /usr/share/applications/mimeinfo.cache
done
check "no VPN settings in the image" bash -c "! ls /etc/gpvpn.conf /etc/skel/.config/gpvpn.json 2>/dev/null | grep -q ."

echo "=== Flatpaks"
for app in com.github.tchx84.Flatseal io.github.flattool.Warehouse io.github.dvlv.boxbuddyrs \
    org.mozilla.firefox org.mozilla.Thunderbird org.videolan.VLC; do
    check "${app} in the default flatpaks" grep -qx "${app}" /etc/flatpak/default-flatpaks/system/install
done
check "com.google.Chrome not in the default flatpaks" bash -c "! grep -qx com.google.Chrome /etc/flatpak/default-flatpaks/system/install"
check "no Firefox RPM (Firefox is the flatpak)" bash -c "! rpm -q firefox"
check "Caffeine extension is enabled by default" bash -c "gsettings get org.gnome.shell enabled-extensions 2>/dev/null | grep -q \"'caffeine@patapon.info'\""
check "Lomotion extension installed" test -s /usr/share/gnome-shell/extensions/lomotion@lorens.com/extension.js
check "Lomotion metadata has its uuid" grep -q '"uuid": "lomotion@lorens.com"' /usr/share/gnome-shell/extensions/lomotion@lorens.com/metadata.json
check "Lomotion extension is enabled by default" bash -c "gsettings get org.gnome.shell enabled-extensions 2>/dev/null | grep -q \"'lomotion@lorens.com'\""
check "CapsLock is Super by default (for Lomotion)" bash -c "gsettings get org.gnome.desktop.input-sources xkb-options 2>/dev/null | grep -q \"'caps:super'\""
check "GNOME dash points at the Firefox flatpak" bash -c "gsettings get org.gnome.shell favorite-apps 2>/dev/null | grep -q \"'org.mozilla.firefox.desktop'\""

echo "=== Container signature policy"
# A policy.json requirement whose key file is missing rejects every pull from
# that registry, including `bootc upgrade` of this image.
for policy in /usr/share/containers/policy.json /etc/containers/policy.json; do
    [[ -f "${policy}" ]] || continue
    mapfile -t KEYS < <(jq -r '.. | objects | .keyPath?, (.keyPaths? // [])[]? | strings' "${policy}")
    if [[ "${#KEYS[@]}" -eq 0 ]]; then fail "${policy} names no signing keys"; fi
    for key in "${KEYS[@]}"; do
        check "${policy}: key ${key} exists" test -s "${key}"
    done
done

echo
if [[ "${FAILED}" -ne 0 ]]; then
    echo "Image checks FAILED"
    exit 1
fi
echo "All image checks passed"
