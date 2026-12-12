#!/usr/bin/env bash

set -xeuo pipefail

# systemd-oomd: kills runaway processes before memory pressure freezes the
# desktop. EL10's systemd-oomd package ships the Fedora defaults
# (oomd.conf.d and per-slice ManagedOOMMemoryPressure), it only needs enabling.
systemctl enable systemd-oomd.service

# No SSH server on a desktop by default. Enable it with
# `sudo systemctl enable --now sshd` when needed.
systemctl disable sshd.service

# Don't hold up boot waiting for the network. Nothing on a desktop needs it
# before login, and the units that do order themselves after
# network-online.target still start (it's just reached at once). The default
# flatpak install (system-flatpak-setup.timer) runs 30s after boot, by which
# time the network is normally up. Re-enable with
# `sudo systemctl enable NetworkManager-wait-online.service` for network mounts
# in /etc/fstab.
systemctl disable NetworkManager-wait-online.service

# No iSCSI on a desktop. iscsi.service also delays the login screen even when
# no iSCSI target is configured: on every interface "up", NetworkManager's
# 04-iscsi dispatcher script queues `systemctl reload iscsi.service`. That job
# waits for network-online.target (iscsi.service is ordered after it), and
# remote-fs.target, which the greeter comes after, waits for the job.
# Disabling isn't enough (the reload still queues), so mask iscsi.service: a
# reload of a masked unit fails at once. Turn it back on with
# `sudo systemctl unmask iscsi.service` and
# `sudo systemctl enable iscsid.socket iscsiuio.socket iscsi-starter.service iscsi-onboot.service`.
systemctl disable iscsid.socket iscsiuio.socket iscsi-starter.service iscsi-onboot.service
systemctl mask iscsi.service

# Update containers that have the io.containers.autoupdate label, for every user
systemctl --global enable podman-auto-update.timer

# Upgrade the packages inside every user's distrobox containers once a week
# (files/system/usr/lib/systemd/user/distrobox-upgrade.*). It only runs the
# containers' package managers; it doesn't move them to a newer image.
systemctl --global enable distrobox-upgrade.timer

# mise tools (files/system/usr/lib/systemd/user/mise-upgrade.*), for every user
# with a ~/.config/mise/config.toml (new users get one from /etc/skel):
# installed/upgraded weekly. Before that, mise installs a missing tool the
# first time it's run in a shell (not_found_auto_install, on by default). The
# skeleton config only takes releases that are at least 2 days old.
systemctl --global enable mise-upgrade.timer

# Update system flatpaks every 4 hours, starting 5 min after boot, so Firefox
# (a flatpak, see 40-flatpaks.sh) gets new releases quickly. Updated apps
# switch to the new version the next time they start.
systemctl enable flatpak-system-update.timer

# Allow mDNS (UDP 5353) in the default firewall zone, so network printers,
# scanners and other devices that announce themselves via Avahi are found.
# EL's public zone doesn't allow it (Fedora Workstation does): without it the
# devices' replies are dropped and CUPS and print dialogs find nothing. This
# also lets this machine answer mDNS queries on the local network.
firewall-offline-cmd --zone=public --add-service=mdns

# All of these are checked in 95-checks.sh
