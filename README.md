# almalinux-atomic

AlmaLinux 10 Atomic with the GNOME desktop, as a [bootc](https://github.com/containers/bootc) image built on
top of `quay.io/almalinuxorg/atomic-desktop-gnome` from the
[AlmaLinux Atomic SIG](https://wiki.almalinux.org/sigs/Atomic.html).

- **Image:** `ghcr.io/sircanist/almalinux-atomic:latest` (signed with [`cosign.pub`](cosign.pub))
- **ISO:** https://pub-c1a8242472a24163bec2e1c6dd9fd8e3.r2.dev/almalinux-atomic-amd64.iso
  ([checksum](https://pub-c1a8242472a24163bec2e1c6dd9fd8e3.r2.dev/almalinux-atomic-amd64.iso-CHECKSUM))

## What it adds to the base image

- Multimedia codecs from EL/EPEL
- NVIDIA driver: AlmaLinux's prebuilt, Secure Boot signed open kernel modules (Turing / GTX 16xx and newer),
  CUDA libraries and the container toolkit. nouveau is disabled.
- distrobox, buildah, htop, ncdu, powertop, fastfetch, fzf, GitHub CLI (gh), btrfs-progs, JetBrains Mono, neovim, openconnect; gcc and git for Homebrew
- zram swap, systemd-oomd, fingerprint login
- `podman-auto-update.timer` for all users; sshd is off
- mDNS allowed in the firewall, so network printers and other devices are discovered, and `.local` names
  resolve (nss-mdns)
- NTFS support (ntfs-3g; the EL kernel has no NTFS driver)
- Captive portal detection for hotel/airport Wi-Fi (NetworkManager connectivity checks against
  static.redhat.com every 5 minutes)
- Weekly `distrobox upgrade --all` for all users (`distrobox-upgrade.timer`): upgrades the packages inside
  distrobox containers, not their base image
- mise, from its official RPM repo (it updates with the image). New users get a mise config from
  `/etc/skel` (claude and Docker Sandboxes `sbx`, latest releases that are at least 2 days old) and shell
  activation in `~/.bashrc.d/mise.sh`. A missing tool is installed the first time it's run in a shell, and
  `mise-upgrade.timer` installs/upgrades the tools weekly for every user with a `~/.config/mise/config.toml`
- [gpvpn](https://github.com/sircanist/gpvpn): GlobalProtect VPN with SAML login in the browser, on top of
  openconnect. Run `gpvpn setup` once per user, then `gpvpn connect NAME` or a `myvpn://NAME` bookmark.
  Several VPNs can be saved. The version is pinned in
  `files/scripts/13-gpvpn.sh`; bump it by hand
- System flatpaks are updated every 4 hours (`flatpak-system-update.timer`); an updated app switches to the new
  version when it next starts
- Firefox is the Flathub flatpak, not the base image's RPM (EL ships the ESR), so it gets new releases on release day
- Caffeine GNOME extension (EPEL), enabled by default: a top bar toggle that keeps the screen on and stops
  auto suspend
- Lomotion GNOME extension, enabled by default: one-handed workspace control with CapsLock. CapsLock + A / S
  switches workspace, D / F moves the window there, E switches windows, Z toggles fullscreen, Q closes the window;
  tap CapsLock for the overview, twice for the app grid. It makes CapsLock a Super key (`caps:super`, added to
  your other `xkb-options`) and takes over Super+A and Super+S. Turn it off with
  `gnome-extensions disable lomotion@lorens.com`. Its code is vendored (LGPL-3.0-or-later) in
  [`files/system/usr/share/gnome-shell/extensions/lomotion@lorens.com/`](files/system/usr/share/gnome-shell/extensions/lomotion@lorens.com/)
  from [upstream](https://github.com/lorens-osman-dev/lomotion), with fixes listed at the top of `extension.js`;
  upstream changes don't come in on their own
- Default flatpaks: Flatseal, Warehouse, BoxBuddy, Firefox, Thunderbird, VLC. They are installed on
  boot, and installed again if removed.

## Using it

**Install:** boot the ISO. It starts a live session; the image is inside the ISO, so installing doesn't need a
network connection.

**Switch from an AlmaLinux Atomic Desktop image:**

```sh
sudo bootc switch ghcr.io/sircanist/almalinux-atomic:latest
```

From then on, updates must be signed with this repo's key.

**Update, status, rollback:**

```sh
sudo bootc upgrade     # also runs in the background; applies on the next boot
bootc status
sudo bootc rollback
```

**SSH server:** `sudo systemctl enable --now sshd`

**GPU in containers:** `podman run --device nvidia.com/gpu=all ...` (add `--security-opt=label=disable` if
SELinux blocks access to the device).

**Homebrew** isn't preinstalled. Install it with the official installer, then add it to your shell:

```sh
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
echo 'eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv)"' >> ~/.bashrc
```

It lives in `/home/linuxbrew` (on `/var/home`, kept across image updates) and only updates when you run
`brew upgrade`.

### Try GlobalProtect from GNOME's VPN menu

This branch includes the stock NetworkManager OpenConnect service and GNOME
authentication dialog. To try them on a booted image, disconnect any active
GPVPN tunnel and run this once as your desktop user. Replace `vpn.example.com`
with your VPN host.

```bash
nmcli connection add type vpn vpn-type org.freedesktop.NetworkManager.openconnect \
    con-name 'Work VPN trial' connection.permissions "user:$(id -un)" \
    vpn.data 'gateway=vpn.example.com,protocol=gp,enable_csd_trojan=yes,csd_wrapper=/usr/bin/gpvpn'
```

In GNOME Quick Settings, open **VPN** and select **Work VPN trial**. Start the
test here so it exercises the plugin's login dialog. The profile requests
GPVPN's HIP reporting script. Browser SAML and gateway acceptance of that
report still need verification on a real connection.

After signing in, check that `nmcli connection show --active` lists the trial
profile. Resolve an internal hostname, reach an internal service, and verify
HIP acceptance with the VPN administrator. Switch Wi-Fi and repeat the service
check. Disconnect in GNOME and confirm the profile disappears from the active
list. The existing `myvpn://` bookmarks continue to start standalone GPVPN.

Remove the trial profile with `nmcli connection delete id 'Work VPN trial'`.

## Maintenance

### How updates get in

- **New base image or other image dependency:** Dependabot checks the `FROM` lines in the [Dockerfile](Dockerfile)
  daily ([config](.github/dependabot.yml)) and opens a PR after a one-day cooldown (GitHub's default is 3 days). The
  [auto-merge workflow](.github/workflows/auto-merge-dependabot.yml) merges it when the required check passes
  (`CI result`, set in the `main` branch ruleset); the merge publishes a new `latest`.
- **Changes that don't touch the image** (README, `bug-reports/`, `tools/`, the Makefile, the ISO, cleanup and
  Dependabot workflows) don't build it: the `Changes` job of the build workflow decides, and `CI result` passes
  without a build. Add new files of that kind to its `IGNORE` list.
- **Packages this image adds** (NVIDIA driver, EPEL tools, ...): the weekly build (Saturday 10:00 UTC) rebuilds
  when one of them has an update.
- **GitHub Actions versions:** Dependabot opens PRs, merge them by hand.
- **atomic-ci:** the reusable build, release and ISO workflows come from our fork,
  [sircanist/atomic-ci](https://github.com/sircanist/atomic-ci), not from AlmaLinux/atomic-ci. The fork's
  `sircanist` branch is an upstream release plus our changes (ISO kernel detection; rechunking that keeps the
  previous image's layer plan, so an update only downloads the layers whose packages changed; zstd instead of
  gzip layers; its internal actions load from the fork too), tagged `v<upstream>-sircanist.<n>`. Dependabot only sees the fork's tags, so after an
  upstream release: rebase the `sircanist` branch onto it, set `INTERNAL_ACTIONS_REF` in its
  `build-image.yml` and `build-iso.yml` to the new tag, tag it, push, and update the pins in `build.yml`,
  `build-iso.yml` and `ATOMIC_CI_REF` in the Makefile.
- **ISO:** built on the 1st of every month, or by hand (Actions → Build ISO → Run workflow). It packs the
  current `latest`.
- **Old images:** [cleanup-images.yml](.github/workflows/cleanup-images.yml) deletes a PR's images
  (`pr-<N>`, `<N>_merge*`) when it's closed, and every Sunday any PR images and untagged images older than a
  week. Tagged releases (`latest`, versions, `sha-*`) and their signatures stay. Run it by hand for a dry run.

### CVE scan

The `CVE scan` job in the [build workflow](.github/workflows/build.yml) scans the image with
[Grype](https://github.com/anchore/grype) after every build of `main` (not for PRs), and every Saturday also when
the weekly build was skipped (it then scans the current `latest` from the registry). After a build it scans the
build's SBOM (its RPMs) instead of pulling the image again, which takes seconds instead of minutes. The SBOMs
are generated in parallel with testing and promoting the image, so they don't delay `latest`. It only reports CVEs that already have a fix in the repos, and
never fails the build. Results: Security → Code scanning, the run's summary, and the `grype-sarif` artifact.
A fixable CVE in a package from the base image usually goes away with the next base image bump; one in a
package this image adds goes away with the next weekly rebuild.

### Secrets and tokens

| Name | Kind | Used for | Expires |
|---|---|---|---|
| `DEPENDABOT_TOKEN` | **Dependabot** secret: fine-grained PAT for this repo, Contents + Pull requests read/write | Auto-merging Dependabot PRs | **Sun, Jan 10 2027** |
| `SIGNING_SECRET` | Actions secret: cosign private key | Signing images | Never. Keep a backup: without it, installed systems can't verify new images. |
| `R2_ACCOUNT_ID`, `R2_ACCESS_KEY_ID`, `R2_SECRET_ACCESS_KEY` | Actions secrets | Uploading the ISO | If a TTL was set on the Cloudflare API token |
| `R2_BUCKET` | Actions **variable** | ISO bucket name | – |

When `DEPENDABOT_TOKEN` expires, auto-merge stops without an error on the PR: Dependabot PRs just stay open.
GitHub emails you before it expires. To renew, regenerate it under Settings → Developer settings → Personal
access tokens → Fine-grained tokens (new expiry: up to a year, or none), then store it again:

```sh
gh secret set DEPENDABOT_TOKEN --app dependabot --repo sircanist/almalinux-atomic
```

Then update the date above.

### Repository layout

- [`files/system/`](files/system/) is copied into the image as is.
- [`files/scripts/`](files/scripts/) run in order during the build, then `cleanup.sh`:
  - `00-versionlock.sh` locks the kernel (and anything the base image installed from a COPR, normally nothing)
    to the base image's versions
  - `01-disable-copr.sh` turns off any COPR repos the base image enables, for the rest of the build and on
    installed systems: nothing this image adds comes from a COPR. To use one anyway: `--enablerepo='copr:*'`
  - `10-base.sh` … `50-services.sh` add packages, mise, the NVIDIA driver, flatpaks and service defaults
  - `80-initramfs.sh` rebuilds the initramfs after the driver is in place
  - `90-signing.sh`, `91-image-info.sh` come from the AlmaLinux template
  - `95-checks.sh` fails the build if the image isn't as intended. The `Test image` job runs it again against
    the pushed image.

### Building locally

```sh
make image          # build with podman
make iso            # live ISO with the installer, using image-builder
make qcow2          # VM disk
make run-qemu-iso   # boot the ISO in QEMU (run-qemu-qcow for the qcow2)
```

Needs podman, and sudo for the image-builder targets.
