<!--
SPDX-License-Identifier: Apache-2.0
Author: reeloc10 <reeloc10@users.noreply.github.com>
AI assisted: Gemini
-->

# BIOS/CSM to UEFI Conversion Guide (Fedora 45 on MSI Z270 Gaming M3) and dedicated swap partition addition

Author: reeloc10 <reeloc10@users.noreply.github.com>

License: Apache-2.0 (`SPDX-License-Identifier: Apache-2.0`)

Hardware target: MSI Z270 Gaming M3 (MS-7A62), Intel Core

Fallback OS exists

AI assisted: Gemini

> [!WARNING]
> Best used offline with network disconnected to reduce attack surface

> [!CAUTION]
> Still under test

## Live USB Credentials

- **Username:** `liveuser`
- **Password:** *(blank — press `Enter`)*
- **Root / `sudo`:** Passwordless `sudo` enabled in the live session; if prompted for `root`, leave blank and press `Enter`.

## Pre-Flight & Safety Notes

- Do **not** run `parted resizepart` to shrink a GPT partition while its LVM PV / root filesystem is actively mounted.
- Replace `<DISK>` (e.g., `/dev/nvme0n1` or `/dev/sda`), `<PV_PART>` (e.g., `/dev/nvme0n1p3` or `/dev/sda3`), `<SWAP_PART>` (e.g., `/dev/nvme0n1p4` or `/dev/sda4`), `<ESP_PART>` (e.g., `/dev/nvme0n1p5` or `/dev/sda5`), `<VG>`, and `<LV>` with the exact values reported by `lsblk` and `lvs`.
- Fallback: If `parted` fails due to GPT backup header placement, trailing partitions, or extent layout, perform a clean Fedora 45 UEFI reinstall on the target disk.

> [!WARNING]
> Resizing a wrong partition **can** cause data loss

> [!TIP]
> Remember your current /etc/fstab for reference

## Step 1: Pre-Install UEFI Packages & Shrink the LVM Physical Volume While Mounted (Booted Fedora 45)

Before rebooting into the Live USB, install the UEFI bootloader packages on your hardened Fedora 45 system so the Live USB never needs network access or `dnf`/`rpm` transactions:

```sh
UEFI_DEPS=(
  shim-x64
  grub2-efi-x64
  efibootmgr
)

dnf --setopt=install_weak_deps=0 install --downloadonly --assumeno "${UEFI_DEPS[@]}"
# Review the transaction, then stage for next boot:
sudo dnf --setopt=install_weak_deps=0 install "${UEFI_DEPS[@]}" --offline
```

Next, confirm your Volume Group has enough free space (at least `~17408 MiB` = `16384 MiB` swap + `600 MiB` ESP + safety margin) and shrink the Physical Volume while the filesystem is mounted so no allocated extents remain at the tail of the PV:

```sh
# Check free space in the VG and extent layout on the PV
sudo vgs -o vg_name,vg_size,vg_free
sudo pvs --units m
sudo pvs -v --segments <PV_PART>

# Shrink PV to leave ~17408 MiB free at the tail (replace <NEW_PV_SIZE_MIB>)
sudo pvresize --setphysicalvolumesize <NEW_PV_SIZE_MIB>M <PV_PART>

# Verify the new smaller PSize with zero errors
sudo pvs --units m
```

## Step 2: Switch Firmware to UEFI & Boot Live USB in UEFI Mode

1. Reboot into the **MSI Z270 Gaming M3 (MS-7A62)** BIOS (`Delete`).
2. Set boot mode to **UEFI** (disable Legacy/CSM).
3. Save and exit, open the boot menu (`F11`), and select the **`UEFI:`** entry for the Fedora 45 Live USB.
4. Log in as `liveuser` (blank password) and verify UEFI runtime services are active:

```sh
[ -d /sys/firmware/efi ] && echo "UEFI" || echo "Legacy/CSM"
mount | grep efivarfs
```

## Step 3: Inspect Disk Layout & Confirm Target Is Unmounted

```sh
lsblk -o NAME,SIZE,TYPE,FSTYPE,PARTTYPE,MOUNTPOINT
sudo pvs --units m
sudo vgs
sudo lvs -o lv_path,lv_size,vg_name
sudo parted -s <DISK> unit MiB print
```

If any LV/partition on `<DISK>` is auto-mounted by the live desktop, deactivate/unmount it before resizing the GPT partition:

```sh
sudo swapoff -a
sudo vgchange -an <VG>
```

## Step 4: Shrink the GPT Partition, Create 16 GiB Swap, and Create a 600 MiB FAT32 ESP

Note the exact end of your shrunk LVM PV in MiB (add a small safety margin, e.g., `1`–`4` MiB past the PV end, aligned to `MiB`), shrink the PV partition, carve out `16384 MiB` (`16 GiB`) for swap, and allocate a `600 MiB` EFI System Partition at the tail:

```sh
# Shrink LVM partition <N> to <PV_END_MIB>MiB
sudo parted -s <DISK> resizepart <N> <PV_END_MIB>MiB

# Create 16 GiB (16384 MiB) swap partition right after <PV_END_MIB>MiB
sudo parted -s <DISK> mkpart swap linux-swap <SWAP_START_MIB>MiB <SWAP_END_MIB>MiB

# Create 600 MiB ESP right after swap
sudo parted -s <DISK> mkpart ESP fat32 <ESP_START_MIB>MiB <ESP_END_MIB>MiB

# Set EFI System Partition flags on the new ESP partition number <ESP_N>
sudo parted -s <DISK> set <ESP_N> esp on

# Refresh kernel partition table view
sudo partprobe <DISK>

# Format swap and ESP
sudo mkswap -L SWAP <SWAP_PART>
sudo mkfs.vfat -F 32 -n EFI <ESP_PART>

# Verify filesystems and UUIDs
sudo blkid <SWAP_PART> <ESP_PART>
sudo parted -s <DISK> unit MiB print
```

## Step 5: Mount Fedora, Wire Swap & `/boot/efi`, and Deploy UEFI Shim/GRUB (Offline)

Activate the Volume Group and mount the Fedora root Logical Volume and `/boot` (if separate):

```sh
sudo vgchange -ay <VG>
sudo mount /dev/mapper/<VG>-<LV> /mnt

# If /boot is a separate partition, mount it here:
# sudo mount <BOOT_PART> /mnt/boot
```

Back up the pre-installed EFI files from `/mnt/boot/efi`, mount the new FAT32 ESP over `/mnt/boot/efi`, and copy them into the ESP:

```sh
sudo cp -a /mnt/boot/efi/. /var/tmp/efi-backup/
sudo mount <ESP_PART> /mnt/boot/efi
sudo cp -a /var/tmp/efi-backup/. /mnt/boot/efi/

# Verify EFI binaries are present on the ESP
ls -la /mnt/boot/efi/EFI/fedora/
```

Bind-mount virtual filesystems (including `efivars` for NVRAM registration) and `chroot`:

```sh
for d in /dev /dev/pts /proc /sys /sys/firmware/efi/efivars; do
  sudo mount --bind "$d" "/mnt$d"
done

sudo chroot /mnt
```

Inside the `chroot`:

```sh
# Record swap and ESP UUIDs and add both to /etc/fstab if not already present
SWAP_UUID=$(blkid -s UUID -o value <SWAP_PART>)
ESP_UUID=$(blkid -s UUID -o value <ESP_PART>)
echo "UUID=${SWAP_UUID} none swap defaults 0 0" >> /etc/fstab
echo "UUID=${ESP_UUID} /boot/efi vfat umask=0077,shortname=winnt 0 2" >> /etc/fstab

# Regenerate GRUB config and register UEFI NVRAM boot entry
grub2-mkconfig -o /boot/efi/EFI/fedora/grub.cfg
efibootmgr --create --disk <DISK> --part <ESP_N> --label "Fedora" --loader '\EFI\fedora\shimx64.efi'

# Verify the new UEFI entry before exiting
efibootmgr -v

exit
```

Clean up mounts and reboot:

```sh
for d in /sys/firmware/efi/efivars /sys /proc /dev/pts /dev /boot/efi /boot; do
  sudo umount -R "/mnt$d" 2>/dev/null || true
done
sudo umount -R /mnt
sudo systemctl reboot
```

## Step 6: Post-Reboot Verification

After booting Fedora 45 in UEFI mode:

```sh
[ -d /sys/firmware/efi ] && echo "UEFI" || echo "Legacy/CSM"
findmnt /boot/efi
swapon --show
efibootmgr -v
```

Confirm `/sys/firmware/efi` exists, `/boot/efi` is mounted as `vfat`, `swapon --show` lists the 16G swap partition, and `efibootmgr -v` lists a `fedora` UEFI entry pointing to your ESP.
