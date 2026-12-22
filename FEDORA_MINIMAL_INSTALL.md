# Minimal Desktop Installation

## Bootable DOK from Fedora 45 Server ISO

Instructions for writing the Fedora 45 Server ISO to a USB flash drive (Disk-on-Key / DOK) using standard Linux CLI tools.

### Prerequisites

- **Target DOK:** 8 GB or larger USB flash drive (all existing data on the drive will be permanently erased).
- **ISO Image:** Downloaded Fedora 45 Server ISO (`Fedora-Server-dvd-x86_64-*.iso` or Netinstall).
- **Checksum File:** Corresponding Fedora `*-CHECKSUM` file.

### 1. Verify the ISO Checksum

Before writing the image, confirm the ISO integrity using SHA-256:

```bash
sha256sum -c Fedora-Server-*-CHECKSUM --ignore-missing
```

Expected output should include `OK` next to the downloaded `.iso` filename.

### 2. Identify the DOK Device Node

List block devices to find the correct USB device (e.g., `/dev/sdb`, `/dev/sdc`):

```bash
lsblk -o NAME,SIZE,TRAN,MODEL,MOUNTPOINT
```

Verify that:
- `TRAN` is `usb`.
- `SIZE` and `MODEL` match your DOK.
- You use the whole disk device node (e.g., `/dev/sdX`), **not** a partition (e.g., `/dev/sdX1`).

### 3. Unmount Existing Partitions

If any partitions on the DOK were auto-mounted, unmount them first:

```bash
sudo umount /dev/sdX*
```

Confirm with `lsblk` that no `MOUNTPOINT` entries remain for `/dev/sdX`.

### 4. Write the ISO to the DOK

> [!WARNING]
> Writing directly to `/dev/sdX` destroys all partitions and data on that drive. Double-check the device letter before executing.

```bash
sudo dd if=/path/to/Fedora-Server-dvd-x86_64-*.iso of=/dev/sdX bs=4M status=progress conv=fsync
```

Wait until `dd` exits with status `0` and all write buffers finish flushing.

### 5. Safely Eject

```bash
sudo eject /dev/sdX
```

Confirm `/dev/sdX` no longer appears in `lsblk` before physically unplugging the DOK.

### 6. Booting the Installer

1. Insert the DOK into the target machine.
2. Open the UEFI/BIOS one-time boot menu (typically `F11` on MSI boards, `F12`, `Esc`, or `Del`).
3. Select the **UEFI** entry for the USB drive to launch the Fedora Server installer.

## Server Configuration

> [!TIP]
> One may add `inst.graphical` and `console=ttyS0,115200` before `console=tty0` for better UI.

1. Language Setting: English (United States)
2. Installation Source: auto-detected
3. Root account is disabled
4. Create an administrator user
5. Standard only

## Post Install

### 1. Verify Grub Configuration

Removing default `quiet` setting:

```bash
sudo grubby --update-kernel=ALL --remove-args="quiet"
```

### 2. Set History Size

- Verify configuration:

```bash
export | grep "HIST"
```

- In your `.bashrc`:

```bash
HISTSIZE=100000
HISTFILESIZE=100000
```

### 3. Activate Firewall

```bash
sudo firewall-cmd --list-all
sudo firewall-cmd --permanent --new-policy=outbound-restrict
sudo firewall-cmd --permanent --policy=outbound-restrict --add-ingress-zone=HOST
sudo firewall-cmd --permanent --policy=outbound-restrict --add-egress-zone=ANY
sudo firewall-cmd --permanent --policy=outbound-restrict --set-target=drop
sudo firewall-cmd --permanent --policy=outbound-restrict --add-service=https
sudo firewall-cmd --permanent --policy=outbound-restrict --add-service=dns
sudo firewall-cmd --permanent --policy=outbound-restrict --add-service=ntp

sudo firewall-cmd --list-all
sudo firewall-cmd --reload
sudo firewall-cmd --list-all

sudo firewall-cmd --get-active-zones
sudo firewall-cmd --list-all-zones
sudo firewall-cmd --get-policies
sudo firewall-cmd --list-all

sudo firewall-cmd --zone=drop --remove-forward --permanent
sudo firewall-cmd --reload

sudo firewall-cmd --get-active-zones
sudo firewall-cmd --list-all-zones
sudo firewall-cmd --get-policies
sudo firewall-cmd --list-all
```

> [!WARNING]
> Verify outbound HTTP (port 80) is dropped and hangs/times out using `nc`:
>
> ```bash
> nc -vz -w 5 www.google.com 443
> nc -vz -w 5 www.google.com 80
> ```
>
> Expected: connection times out after 5 seconds (whereas port `443` should succeed).

- Without `--setopt fedora.metalink='https://mirrors.fedoraproject.org/metalink?repo=fedora-$releasever&arch=$basearch&protocol=https'`, `dnf` may use HTTP and rsync outbound ports to fetch RPMs and repository metadata.

### 4. Install Additional RPMs from Fedora Official Repositories

- Verify still offline:

```bash
nmcli connection show
```

- Disable Cisco repository:

```bash
dnf repo list
dnf repo list --all
sudo dnf config-manager disable fedora-cisco-openh264
dnf repo list
dnf repo list --all
```

- Enable GPG (some flags may be disabled by default):

```bash
dnf --dump-main-config | grep gpg
sudo dnf config-manager setopt gpgcheck=1
sudo dnf config-manager setopt gpgcheck_policy=all
sudo dnf config-manager setopt localpkg_gpgcheck=1
sudo dnf config-manager setopt pkg_gpgcheck=1
sudo dnf config-manager setopt repo_gpgcheck=1
```

- Remove unrequired packages:

```bash
sudo dnf remove sssd-client sssd-common bluez
```

- Remove any installed by default `*firmware.noarch` packages you do not need to reduce future upgrades
  - Will be evident in a future `dnf upgrade`


- Install additional Desktop support (GNOME):

```bash
ADDITIONAL_DEPS=(
  gdm
  gnome-session
  gnome-shell
  gnome-control-center
  gnome-settings-daemon
  xdg-desktop-portal
  xdg-desktop-portal-gnome
  pipewire
  wireplumber
  pipewire-pulseaudio
  pipewire-alsa
  gstreamer1-plugins-good
  ptyxis
  systemd-oomd-defaults
  libcanberra-backend-pulse
  NetworkManager-config-connectivity-fedora
  alsa-ucm
  alsa-utils
  pipewire-config-raop
  pipewire-utils
  gnome-system-monitor
  loupe
  git-core
  neovim
)

sudo dnf --setopt=install_weak_deps=0 install --downloadonly "${ADDITIONAL_DEPS[@]}"
# Review the downloaded packages, then install:
sudo dnf --setopt=install_weak_deps=0 install "${ADDITIONAL_DEPS[@]}" --offline
```

Optional / unclear:
- `gnome-backgrounds` (omit unless you want stock wallpapers)

- Install Fonts group:

```bash
dnf group list --hidden | grep -i font
sudo dnf --setopt=install_weak_deps=0 group install --downloadonly --assumeno fonts
sudo dnf --setopt=install_weak_deps=0 group install fonts --offline
```

### 5. (Optional) Enable RPM Fusion (Free) for Media Codecs

Install `distribution-gpg-keys` and `rpmfusion-free-release` before requesting `libavcodec-freeworld` or `x264-libs`:

```bash
ADDITIONAL_DEPS=(
  distribution-gpg-keys
  rpmfusion-free-release
)

sudo dnf --setopt=install_weak_deps=0 install --downloadonly --assumeno "${ADDITIONAL_DEPS[@]}"
# Review the downloaded packages, then install:
sudo dnf --setopt=install_weak_deps=0 install "${ADDITIONAL_DEPS[@]}" --offline
```

Then install the freeworld codecs:

```bash
dnf --setopt=install_weak_deps=0 install libavcodec-freeworld x264-libs --downloadonly --assumeno
sudo dnf --setopt=install_weak_deps=0 install libavcodec-freeworld x264-libs --offline
```
