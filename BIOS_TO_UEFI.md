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

## USB Credentials

- Not required: `Ctrl+Alt+F3` allows local root shell with no password.
- **Root / `sudo`:** No sudo required. Kept in commands to show root permissions requirement.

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

# Activating the UEFI boot is explained in the next session

exit
```

Clean up mounts and reboot:

```sh
# To exit chroot
exit

for d in /sys/firmware/efi/efivars /sys /proc /dev/pts /dev /boot/efi /boot; do
  sudo umount -R "/mnt$d" 2>/dev/null || true
done
sudo umount -R /mnt
reboot
```

## Step 6: Recovering UEFI Boot Files & NVRAM from a BIOS-Installed Host

### Design Constraint: Why Reinstall Is Required in a UEFI Live/Rescue Chroot
When Fedora is originally installed in **Legacy BIOS mode**, the running host cannot boot via a UEFI-only firmware option, and `/sys/firmware/efi` (along with `efivars`) does not exist during normal runtime. Because of this:

- Even when the required UEFI packages are already installed in the RPMDB (`shim-x64`, `grub2-efi-x64`, `efibootmgr`, `grub2-common`), installing or updating them under BIOS mode cannot populate UEFI NVRAM entries.
- **`grub2-install` is avoided:** On Fedora x86_64 UEFI systems, `grub2-install` may produce an unsupported configuration that bypasses the signed `shim` + `grub2-efi` chain and disables **Secure Boot** support.
- **Offline `reinstall` as state recovery:** Booting a UEFI live/rescue environment and running `dnf --cacheonly reinstall` inside a `chroot` of the installed system recovers the OS boot state without adding new packages, without needing network access, and without pulling from the live USB's own DNF cache.
- **DB nuance:** While reinstalling does not expand the installed package set, it does still record a reinstall transaction in the RPM/DNF history database. Hence there will be DB-write recovery added to the database, which is expected by design.

### Verified Target Packages
All four core packages are already present in the installed host RPMDB (`rpm -q`):
- `shim-x64`
- `grub2-efi-x64`
- `efibootmgr`
- `grub2-common`

*(Optional: `grub2-efi-x64-modules` is not required unless `/boot` needs extra GRUB modules beyond the signed `grubx64.efi` image, and has not been tested.)*

---

### Pre-Flight Check (Non-Root, Current BIOS Host)
Verify that the installed system's DNF cache and metadata can resolve the offline reinstall transaction before rebooting into UEFI media:

```sh
dnf --setopt=install_weak_deps=False --cacheonly reinstall --assumeno \
  shim-x64 grub2-efi-x64 efibootmgr grub2-common
```

> [!NOTE]
> This confirms solver resolution against cached metadata and RPMDB headers, without using `rpm --verifydb` and `rpm -V shim-x64 grub2-efi-x64 efibootmgr grub2-common`.

---

### Recovery Flow (UEFI Live/Rescue Environment)

#### 1. Mount Target Filesystems and Bind `efivars`
Boot the live/rescue media in **UEFI mode**, confirm `/sys/firmware/efi/efivars` is present, and mount the installed Fedora target:

```sh
lsblk -f

# Adjust block devices to match your layout
mount /dev/sdX_root /mnt/sysimage
mount /dev/sdX_boot /mnt/sysimage/boot        # if separate /boot partition
mount /dev/sdX_esp  /mnt/sysimage/boot/efi

mount --bind /dev /mnt/sysimage/dev
mount --bind /proc /mnt/sysimage/proc
mount --bind /sys /mnt/sysimage/sys
mount --bind /run /mnt/sysimage/run
mount --bind /sys/firmware/efi/efivars /mnt/sysimage/sys/firmware/efi/efivars

chroot /mnt/sysimage /bin/bash
```

*Verification:* `mountpoint /boot/efi` exits `0` and `/sys/firmware/efi/efivars` is non-empty.

#### 2. Reinstall Using the Installed System's Offline Cache
Inside the `chroot`, run the cache-only reinstall so DNF uses the installed Fedora system's cache rather than the live USB cache:

```sh
dnf --setopt=install_weak_deps=False --cacheonly reinstall \
  shim-x64 grub2-efi-x64 efibootmgr grub2-common
```

#### 3. Verify EFI Binaries and NVRAM State
Confirm the EFI binaries on the ESP and check whether `efibootmgr` shows a valid `Fedora` entry pointing to the ESP's `PARTUUID`:

```sh
ls -la /boot/efi/EFI/fedora/
efibootmgr -v
```

* `shimx64.efi`, `grubx64.efi`, and `grub.cfg` should be present under `/boot/efi/EFI/fedora/`.
* `efibootmgr -v` should list a `Fedora` entry in `BootOrder` referencing your ESP's `PARTUUID` and `\EFI\fedora\shimx64.efi`.


## Step 7: Post-Reboot Verification

After booting Fedora 45 in UEFI mode:

```sh
[ -d /sys/firmware/efi ] && echo "UEFI" || echo "Legacy/CSM"
findmnt /boot/efi
swapon --show
efibootmgr -v
```

Confirm `/sys/firmware/efi` exists, `/boot/efi` is mounted as `vfat`, `swapon --show` lists the 16G swap partition, and `efibootmgr -v` lists a `fedora` UEFI entry pointing to your ESP.

# EFI Shell Flow / Inspection

## Creating EFI shell DOK for manual UEFI load / review

> [!WARNING]
> **Destructive Media Erase**
>
> Reformatting the USB Disk-on-Key (DOK) erases all existing partitions and data on that device. Before proceeding, make sure any data on the DOK is backed up or easily recoverable (for example, from an existing Server/Live ISO image you can re-flash afterward).

Use Fedora's official `edk2-shell-x64` package to stage an x86_64 UEFI Shell on a removable FAT32 DOK without modifying your internal EFI System Partition's (ESP) `EFI/BOOT/` directory.

### 1. Inspect the Package and Verify Payload Paths via Sysroot

Check the RPM contents and verify the exact shell binary path inside your sysroot (or host root) before copying anything:

```bash
rpm -ql edk2-shell-x64
ls -la /sysroot/usr/share/edk2/ /sysroot/usr/share/qemu/ 2>/dev/null || true
```

If you only want the payload without installing weak dependencies, download/extract it into a scratch directory and confirm the `.efi` binary path before staging.

### 2. Identify the Target DOK and Format as FAT32

Confirm the USB transport and size so you do not target an internal disk:

```bash
lsblk -o NAME,SIZE,TRAN,FSTYPE,MOUNTPOINT
```

Reformat DOK, unmounting any mounted partitions on the target DOK (replace `/dev/sdX` and `/dev/sdX1` with your actual device).

```bash
sudo umount /dev/sdX* 2>/dev/null || true

sudo wipefs -a /dev/sdX
sudo parted -s /dev/sdX mklabel gpt mkpart primary fat32 1MiB 100% set 1 esp on

# Ask kernel to reread the table
sudo partprobe /dev/sdX

# List GPT table
sudo parted -s /dev/sdX print
# Expected: Partition Table: gpt and partition 1 with the esp flag enabled
```

Create a FAT32 filesystem:

```bash
sudo mkfs.vfat -F 32 -n EFI_SHELL /dev/sdX1
```

### 3. Stage `BOOTX64.EFI` on the DOK

Mount the formatted DOK, create `EFI/BOOT/`, and copy the verified `edk2-shell-x64` binary there as `BOOTX64.EFI`:

```bash
sudo mount /dev/sdX1 /mnt/dok
sudo mkdir -p /mnt/dok/EFI/BOOT
sudo cp /sysroot/<verified-path-to-shell-x64.efi> /mnt/dok/EFI/BOOT/BOOTX64.EFI
ls -la /mnt/dok/EFI/BOOT/BOOTX64.EFI
sync
sudo umount /mnt/dok
```

### 4. Boot the Shell and Inspect/Register NVRAM Entries

1. Reboot and open the firmware boot menu (e.g., `F11` on MSI Z270).
2. Select the **UEFI: `<DOK>`** entry to enter `Shell>`.
3. Map filesystems and locate your internal ESP:
   ```text
   map -r
   fs0:
   ls \EFI\fedora\
   ```
4. Inspect current NVRAM boot slots:
   ```text
   bcfg boot dump -v
   ```
5. After clearing any stale NVRAM entry if needed:
   ```text
   bcfg boot dump -v
   bcfg boot rm <index>
   bcfg boot dump -v
   bcfg boot mv <from_index> <to_index>
   bcfg boot dump -v
   ```
   Each step verified using `bcfg boot dump -v`
6. Add the Fedora loader:
   ```text
   bcfg boot dump -v
   bcfg boot add 0 fs0:\EFI\fedora\shimx64.efi "Fedora"
   bcfg boot dump -v
   ```
   *(Adjust `fs#` and the slot index to match your `map -r` and `bcfg boot dump -v` output.)*

   Confirm Fedora points to `\EFI\fedora\shimx64.efi` before exiting the shell.

### 5. Verification

After rebooting into Fedora, confirm the `Fedora` entry persists in `efibootmgr -v`.
