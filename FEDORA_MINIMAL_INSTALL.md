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

> [!IMPORTANT]
> For latest HW support, consider using UEFI BIOS before booting to Live USB, if available.
>
> To verify:
> ```bash
> [ -d /sys/firmware/efi ] && echo "UEFI" || echo "Legacy/CSM"
> ```

### 6. Booting the Installer

1. Insert the DOK into the target machine.
2. Open the UEFI/BIOS one-time boot menu (typically `F11` on MSI boards, `F12`, `Esc`, or `Del`).
3. Select the **UEFI** entry for the USB drive to launch the Fedora Server installer.

> [!TIP]
> Troubleshooting: if you get empty `grub>` prompt, you may have installed the iso to `/dev/sdX1` instead of `/dev/sdX`

## Server Configuration

> [!TIP]
> One may add `inst.graphical` and `console=ttyS0,115200` before `console=tty0` for better UI.

1. Language Setting: English (United States)
2. Installation Source: auto-detected
3. Root account is disabled
4. Create an administrator user
5. Custom Fedora workstation, `Standard` only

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

### 3. Adding Non-administrator User

```bash
sudo useradd twitch1
sudo passwd twitch1
```

### 4. Activate Firewall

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

### 5. Install Additional RPMs from Fedora Official Repositories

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

> [!CAUTION]
> It is best to enable GPG while still **offline**

- Remove unrequired packages:

```bash
sudo dnf remove sssd-client sssd-common bluez
```

- Remove any installed by default `*firmware.noarch` packages you do not need to reduce future upgrades
  - Will be evident in a future `dnf upgrade`

- Upgrade before new packages install:

```bash
# Dry run
dnf --setopt=install_weak_deps=0 upgrade --downloadonly --assumeno
# Review the upgrade and see it matches your expectations

sudo dnf --setopt=install_weak_deps=0 upgrade --offline
```
> [!TIP]
> The http redirect links should time out if the firewall is functional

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

dnf --setopt=install_weak_deps=0 install --downloadonly --assumeno "${ADDITIONAL_DEPS[@]}"
# Review the downloaded packages, then install:
sudo dnf --setopt=install_weak_deps=0 install "${ADDITIONAL_DEPS[@]}" --offline
```

> [!IMPORTANT]
>
> To change boot from console to UI after installation:
> ```bash
> systemctl get-default
> # multi-user.target
> systemctl status gdm
> # Inactive
> sudo systemctl set-default graphical.target
> # Reboot system
> ```
>
> To activate middle mouse button paste:
> ```bash
> gsettings get org.gnome.desktop.interface gtk-enable-primary-paste
> # false
> gsettings set org.gnome.desktop.interface gtk-enable-primary-paste true
> ```

Optional / unclear:
- `gnome-backgrounds` (omit unless you want stock wallpapers)

- Install Fonts group:

```bash
dnf group list --hidden | grep -i font
dnf --setopt=install_weak_deps=0 group install --downloadonly --assumeno fonts
sudo dnf --setopt=install_weak_deps=0 group install fonts --offline
```

### 6. (Optional) Enable RPM Fusion (Free) for Media Codecs

Install `distribution-gpg-keys` and `rpmfusion-free-release` before requesting `libavcodec-freeworld` or `x264-libs`:

```bash
ADDITIONAL_DEPS=(
  distribution-gpg-keys
  rpmfusion-free-release
)

dnf --setopt=install_weak_deps=0 install --downloadonly --assumeno "${ADDITIONAL_DEPS[@]}"
# Review the downloaded packages, then install:
sudo dnf --setopt=install_weak_deps=0 install "${ADDITIONAL_DEPS[@]}" --offline
```

Then install the freeworld codecs:

```bash
dnf --setopt=install_weak_deps=0 install libavcodec-freeworld x264-libs --downloadonly --assumeno
sudo dnf --setopt=install_weak_deps=0 install libavcodec-freeworld x264-libs --offline
```

### 7. (Optional) QEMU

> [!WARNING]
> Still under testing and subject to changes

Install a minimal QEMU setup without `libvirt` or extra architecture emulators:

> [!NOTE]
> `virglrenderer` (and `virtio-vga-gl`) is intentionally omitted:
>
> - **Security:** It exposes the host GPU driver stack to untrusted 3D command streams parsed inside the QEMU process, significantly expanding the attack surface for VM-escape and memory-corruption vulnerabilities.
> - **Effectiveness:** It adds overhead and driver quirks without delivering native Vulkan/3D performance or compatibility.

> [!CAUTION]
> `qemu-device-display-virtio-gpu-pci` provides `virtio-gpu-pci` (no VGA BIOS fallback); `virtio-vga` is in `qemu-device-display-virtio-vga`.
>
> Use standard `virtio-gpu-pci` for software-only VMs, or full `vfio-pci` GPU passthrough when hardware 3D acceleration is needed.
>
> On a BIOS guest with `virtio-gpu-pci`, pre-boot/GRUB output will not appear in the GUI window; use serial (`dchar0`) or a one-off `virtio-vga` override.

```bash
QEMU_DEPS=(
  qemu-img
  qemu-system-x86-core
  qemu-ui-gtk
  qemu-audio-pipewire
  edk2-ovmf
  qemu-device-display-virtio-gpu-pci
)

dnf --setopt=install_weak_deps=0 install --downloadonly --assumeno "${QEMU_DEPS[@]}"
# Review the transaction, then stage for next boot:
sudo dnf --setopt=install_weak_deps=0 install "${QEMU_DEPS[@]}" --offline
```

> [!TIP]
> Suggested qemu command line
>
> ```bash
> qemu-system-x86_64 \
>   -machine q35,accel=kvm \
>   -cpu host \
>   -smp 6,sockets=1,cores=3,threads=2 \
>   -m 12G \
>   -drive file=/path/to/file.qcow2,if=virtio,format=qcow2 \
>   -audiodev pipewire,id=audio0 \
>   -device ich9-intel-hda -device hda-duplex,audiodev=audio0 \
>   -vga none \
>   -device virtio-gpu-pci \
>   -display gtk \
>   -device virtio-keyboard \
>   -device virtio-tablet \
>   -chardev stdio,id=dchar0,signal=off \
>   -serial chardev:dchar0
> ```

#### QEMU Display & GRUB Visibility Notes (Fedora 45 Guest)

##### Summary
- Display device: `-vga none -device virtio-gpu-pci` (no `edid` needed; dynamic resize works).
- Guest firmware: Legacy BIOS (no EFI variables under `/sys/firmware/efi`).
- GRUB menu: Hidden from the graphical window because `virtio-gpu-pci` provides no VGA BIOS fallback; use a serial console or a one-off VGA override when kernel selection is needed.

##### Host & Guest State
- PCI transport: `00:05.0` (`Red Hat, Inc. Virtio 1.0 GPU [1af4:1050]`) bound to `virtio-pci` (`lspci -nnk`).
- DRM/KMS: `virtio_gpu` loaded (`lsmod`), exposing `/dev/dri/card0` and `/dev/dri/renderD128`.

##### Verification Commands
- `[ -d /sys/firmware/efi ] && echo UEFI || echo BIOS` -> `BIOS`
- `lsmod | grep -i virtio; ls -l /dev/dri/`

```bash
lspci -nnk | grep -A3 -iE 'vga|display'
# 00:05.0 Display controller [0380]: Red Hat, Inc. Virtio 1.0 GPU [1af4:1050] (rev 01)
#   Subsystem: Red Hat, Inc. QEMU [1af4:1100]
#   Kernel driver in use: virtio-pci
#   Kernel modules: virtio_pci
lsmod | grep -i virtio; ls -l /dev/dri/
virtio_gpu            131072  2
virtio_dma_buf         12288  1 virtio_gpu
virtio_input           20480  0
...
 ... by-path
 ... card0
 ... renderD128
```

##### Workarounds for Kernel Selection
- Console/debug access: serial console (`-chardev stdio,id=dchar0,signal=off -serial chardev:dchar0`)
- Use legacy `virtio-vga`, provided by `qemu-device-display-virtio-vga`.
- Use VGA locked size: `-device bochs-display,vgamem=33554432,xres=1825,yres=970`.

##### 1. Configure GRUB in the Fedora 45 guest

Edit `/etc/default/grub` to wire GRUB's input/output to the serial UART as well as the console:

```txt
GRUB_TERMINAL_INPUT="serial console"
GRUB_TERMINAL_OUTPUT="serial console"
GRUB_SERIAL_COMMAND="serial --speed=115200 --unit=0 --word=8 --parity=no --stop=1"
```

> [!NOTE]
> GRUB_TERMINAL_OUTPUT="serial console" is replacing GRUB_TERMINAL_OUTPUT="console"

##### 2. Regenerate grub.cfg and clear auto-hide

> [!CAUTION]
> Back up or snapshot the VM image before regenerating `grub.cfg` so you can revert if boot fails

```bash
sudo grub2-editenv - unset menu_auto_hide
sudo grub2-mkconfig -o /boot/grub2/grub.cfg
```

> [!NOTE]
> Serial GRUB output resets/clears the `dchar0` terminal view on boot, hiding the initial launch command and earlier scrollback

#### (Optional) GPU VFIO Preparation

Enable IOMMU in the kernel command line to prepare the host for discrete GPU passthrough (`vfio-pci`):

```bash
sudo grubby --update-kernel=ALL --args="intel_iommu=on iommu=pt"
```

After rebooting, verify that IOMMU is active and your kernel arguments are applied:

```bash
cat /proc/cmdline | grep -E "intel_iommu=on|iommu=pt"
dmesg | grep -iE "DMAR|IOMMU"
```

Once your discrete GPU is installed, inspect its IOMMU group and PCI vendor:device IDs (for both the GPU and its HDMI/DisplayPort audio function):

```bash
lspci -nn | grep -iE "VGA|Display|Audio"

for d in /sys/kernel/iommu_groups/*/devices/*; do
  n=${d#*/iommu_groups/*}; n=${n%%/*}
  printf 'IOMMU Group %s ' "$n"
  lspci -nns "${d##*/}"
done
```

Bind the GPU's PCI IDs to `vfio-pci` via grubby (replace `1002:xxxx,1002:yyyy` with the actual IDs from `lspci -nn`):

```bash
sudo grubby --update-kernel=ALL --args="vfio-pci.ids=1002:xxxx,1002:yyyy rd.driver.pre=vfio-pci"

# Fallback if required
sudo grubby --update-kernel=ALL --remove-args="vfio-pci.ids=1002:xxxx,1002:yyyy rd.driver.pre=vfio-pci"
```

Configure `udev` permissions and `memlock` limits so QEMU can run rootless with VFIO:

> [!NOTE]
> Why `memlock` is needed: when passing through a GPU with VFIO, the kernel must pin (lock) the VM's entire allocated RAM in physical memory so it cannot be swapped out while the GPU performs DMA directly to those addresses. Raising the `memlock` limit allows rootless QEMU to lock that memory instead of failing with `cannot lock memory`.

```bash
# Replace 'twitch1' with your local username
echo 'SUBSYSTEM=="vfio", OWNER="root", GROUP="kvm", MODE="0660"' | sudo tee /etc/udev/rules.d/10-vfio.rules
sudo udevadm control --reload-rules && sudo udevadm trigger

cat <<'EOF' | sudo tee /etc/security/limits.d/99-vfio.conf
twitch1 soft memlock unlimited
twitch1 hard memlock unlimited
EOF
```

After rebooting, verify the GPU is bound to `vfio-pci` and check your active `memlock` limit:

```bash
lspci -nnk -d 1002:xxxx
ulimit -l
```
