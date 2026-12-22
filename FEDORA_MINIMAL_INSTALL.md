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
