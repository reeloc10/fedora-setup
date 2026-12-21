# Esports & Competitive Gaming on Fedora 45 (VFIO)

> [!NOTE]
> **Compliance Policy:** Hypervisor CPUID signatures (`KVM`) remain unmodified (`kvm=on`). No spoof virtualization flags or attempt to bypass anti-cheat checks is used; only titles and circuits that natively allow Linux and unmodified hypervisors under their Terms of Service are viable.

## Overview & Viability

* **Dota 2:** The only major Tier-1 PC esports title whose open-qualifier circuit (*The International* and ESL Pro Tour) runs natively on Linux without requiring a third-party Windows kernel anti-cheat client. Uses user-space Valve Anti-Cheat (VAC).
* **Fighting Games (*Street Fighter 6*, *Tekken 8*, *Guilty Gear Strive*) & *StarCraft II*:** Also remain viable on an unmodified Linux VM with AMD VFIO, though their prize pools and organizational salaries are smaller than Tier-1 MOBAs/shooters.
* **Blocked Circuits (Out of Scope):**
  * *Valorant* (VCT): Blocked by Riot Vanguard (requires bare-metal Windows, Ring-0 kernel driver, TPM 2.0, and Secure Boot).
  * *Apex Legends* (ALGS): Linux/Proton support **revoked** by EA/Respawn.
  * *Counter-Strike 2* (Majors): Native Linux client works on Valve servers, but the pro qualifier pathway (FACEIT) requires a Windows Ring-0 anti-cheat client.

### Hardware & VM Prerequisites

* **GPU Acceleration:** Requires an AMD discrete GPU passed through via `vfio-pci` using the open-source `amdgpu` kernel driver and `Mesa RADV` Vulkan stack (`llvmpipe` software rendering is insufficient).
* **Memory / Debugger Hygiene:** Ensure no active debuggers or memory-inspection tools (`gdb`, `lldb`, custom trace hooks) are attached to Steam or game processes during multiplayer sessions to avoid VAC flags.

---

## Various Isolation Options

> [!NOTE]
> Unprivileged `bwrap` and Flatpak improve **containment hygiene** (keeping 32-bit libraries, caches, and mounts separated), but neither provides a root-enforced security boundary against code running under the same user ID (`UID`).

| Dimension | `bwrap` Custom Sysroot (User Namespace) | Flatpak (`com.valvesoftware.Steam`) | Native RPM (`steam` via RPM Fusion) |
| :--- | :--- | :--- | :--- |
| **32-Bit (`i686`) & Runtime Placement** | Contained inside a dedicated sysroot directory; host Fedora RPM tree stays clean. | Contained inside Flatpak/OSTree runtime and app storage (`~/.var/app/...`); host RPM tree stays clean. | Installed directly on the host via DNF alongside 32-bit compatibility packages. |
| **Host Package / Daemon Footprint** | Uses existing `bubblewrap` without pulling in `flatpak`, `ostree`, or `composefs`. | Pulls in `flatpak`, `ostree-libs`, `composefs-libs`, and related runtime tooling. | Avoids `flatpak`/`ostree`, but adds RPM Fusion repos and 32-bit RPM packages to the host. |
| **Mount & Environment Control** | High explicit control: you choose exact bind mounts, read-only/read-write paths, unshared namespaces, and `--clearenv`. | Managed via Flatpak permissions and `flatpak override`; default sandbox still needs overrides for extra paths/devices. | Minimal containment: runs directly in the user session with standard desktop paths and environment. |
| **Nested Container Interaction (`pressure-vessel`)** | Requires nested user namespaces to work smoothly; higher risk of mount or namespace friction during game launch. | Designed around Flatpak + `pressure-vessel` integration, though still requires proper device/filesystem access. | Uses `pressure-vessel` directly on the host without an outer `bwrap` wrapper. |
| **Permission & Security Boundary** | **Containment hygiene, not root-level security:** runs unprivileged under your UID; anything mounted read-write remains accessible within user permissions. | **User-level sandbox with caveats:** isolates files/permissions by default, but games still require GPU/input/audio/network access and may need overrides. | **No extra sandbox layer:** relies on standard Linux user permissions and `udev` device rules. |
| **Failure & Debugging Clarity** | High transparency and full control over wrapper flags, but errors can stem from missing bind mounts or nested namespace limits. | Predictable Flatpak packaging, but permission/portal/path issues require inspecting Flatpak overrides and portals. | Familiar DNF/RPM logs and direct host paths, at the cost of mixing 32-bit game dependencies into the host OS. |

---

## DOTA 2

### Account & Client Prerequisites

* **Steam-Only Distribution:** *Dota 2* has *no standalone launcher*; it requires the Steam client and a valid Steam account.
* **Ranked & Qualifier Eligibility:**
  * **100 Hours Unranked:** Required on new accounts before Ranked Matchmaking unlocks.
  * **Phone Verification:** A unique, non-VoIP mobile phone number must be linked to the Steam/Dota account (90-day cooldown if unlinked).

### How to Install (Direct Steam With No Isolation)

1. **Verify Vulkan & Mesa RADV Drivers:**
   Confirm the passed-through AMD Radeon GPU is active and exposed via Vulkan (install `mesa-vulkan-drivers` and `vulkan-tools` if missing):
   ```bash
   sudo dnf install --setopt=install_weak_deps=False mesa-vulkan-drivers vulkan-tools
   vulkaninfo --summary
   ```

2. **Enable RPM Fusion (Free & Nonfree):**
   Steam is distributed via RPM Fusion Nonfree. Install both release packages with GPG verification:
   ```bash
   sudo dnf install \
     https://download1.rpmfusion.org/free/fedora/rpmfusion-free-release-$(rpm -E %fedora).noarch.rpm \
     https://download1.rpmfusion.org/nonfree/fedora/rpmfusion-nonfree-release-$(rpm -E %fedora).noarch.rpm
   ```

3. **Install Steam Client (Native RPM):**
   Install the native RPM package rather than Flatpak to avoid duplicate runtime overhead:
   ```bash
   sudo dnf install --setopt=install_weak_deps=False steam
   ```

4. **Install Dota 2 (Native Linux Build):**
   * Launch `steam` and sign in.
   * Locate **Dota 2** (AppID `570`) in the store/library and click **Install**.
   * Ensure **Steam Play / Proton** compatibility overrides are **unchecked** under *Properties → Compatibility* so Steam downloads the native Linux Vulkan binary (`Steam Linux Runtime 3.0 (sniper)`) rather than the Windows build.
   * *(Optional)* Add `-novid -console` under *Properties → General → Launch Options*.

### How to Install (Bubblewrap/Sysroot)

Enable rpmfusion-nonfree to download steam rpm, and then create a union of repos data from the sysroot and main system to get dependencies list and later auto download them using init_common_extractor.zsh

```bash
PACKAGES="/var/tmp/isolation/packages"
SYSROOT="/var/tmp/isolation/sysroot"
RPM_FILE="rpmfusion-nonfree-release-45.noarch.rpm"

mkdir -p "$PACKAGES" "$SYSROOT"
cd "$PACKAGES"

env PYTHONPATH=/dev/shm/clones/urllib-inspector/ \
  python3 /dev/shm/clones/urllib-inspector/urllib_inspector.py \
  "https://download1.rpmfusion.org/nonfree/fedora/${RPM_FILE}" > "$RPM_FILE"

# Key originated from distribution-gpg-keys
rpm --root="$SYSROOT" --import "/usr/share/distribution-gpg-keys/rpmfusion/RPM-GPG-KEY-rpmfusion-nonfree-fedora-45"
rpm --root="$SYSROOT" --checksig "$PACKAGES/$RPM_FILE"
rpm2cpio "$RPM_FILE" | cpio -idmuv -D "$SYSROOT"
```

- Prepare unified repo data and requirements download:

```bash
zsh /dev/shm/clones/fedora-setup/repos_unions_sysroot.zsh

# Pass it to parse_dnf_install_reqs.py:
zsh /dev/shm/clones/fedora-setup/repos_unions_sysroot.zsh | /dev/shm/clones/fedora-setup/parse_dnf_install_reqs.py
```

> [!IMPORTANT]
> Sysroot configuration is redundant ; inherit gpg definition from your main dnf.

> [!IMPORTANT]
> Several adjustments are required: install steam manually from rpmfusion-nonfree repository installed to sysroot, remove nonfree packages from requirements.
```bash
dnf --installroot=/var/tmp/isolation/sysroot --dump-main-config | grep gpg
# gpgcheck = 0
# gpgcheck_policy = legacy
# gpgkey_dns_verification = 0
# localpkg_gpgcheck = 0
# pkg_gpgcheck = 0
# repo_gpgcheck = 0
dnf --dump-main-config | grep gpg
# gpgcheck = 1
# gpgcheck_policy = all
# gpgkey_dns_verification = 0
# localpkg_gpgcheck = 1
# pkg_gpgcheck = 1
# repo_gpgcheck = 1

dnf --setopt gpgcheck=1 --setopt gpgcheck_policy=all --setopt localpkg_gpgcheck=1 --setopt pkg_gpgcheck=1 --setopt repo_gpgcheck=1 --installroot=/var/tmp/isolation/sysroot --dump-main-config | grep gpg
# gpgcheck = 1
# gpgcheck_policy = all
# gpgkey_dns_verification = 0
# localpkg_gpgcheck = 1
# pkg_gpgcheck = 1
# repo_gpgcheck = 1

dnf --setopt gpgcheck=1 --setopt gpgcheck_policy=all --setopt localpkg_gpgcheck=1 --setopt pkg_gpgcheck=1 --setopt repo_gpgcheck=1 --installroot=/var/tmp/isolation/sysroot --releasever=45 --dump-repo-config="rpmfusion-nonfree rpmfusion-nonfree-updates" | grep metalink
# metalink = https://mirrors.rpmfusion.org/metalink?repo=nonfree-fedora-updates-released-45&arch=x86_64
# metalink = https://mirrors.rpmfusion.org/metalink?repo=nonfree-fedora-45&arch=x86_64

dnf --setopt gpgcheck=1 --setopt gpgcheck_policy=all --setopt localpkg_gpgcheck=1 --setopt pkg_gpgcheck=1 --setopt repo_gpgcheck=1 --installroot=/var/tmp/isolation/sysroot --releasever=45 --setopt=install_weak_deps=False --setopt=rpmfusion-nonfree.metalink='https://mirrors.rpmfusion.org/metalink?repo=nonfree-fedora-45&arch=x86_64&protocol=https' --setopt=rpmfusion-nonfree-updates.metalink='https://mirrors.rpmfusion.org/metalink?repo=nonfree-fedora-updates-released-45&arch=x86_64&protocol=https' download steam
# Downloading Packages:
#  steam-0:1.0.0.87-4.fc45.x86_64

rpm --root="$SYSROOT" --checksig steam-1.0.0.87-4.fc45.x86_64.rpm
# steam-1.0.0.87-4.fc45.x86_64.rpm: digests signatures OK
```
- Replace `vvdec-libs-3.3.0-4.fc45.x86_64` with `vvdec-libs-3.2.0-1.fc45.x86_64` **only if weak dependencies are included**
- Remove **fdk-aac / openh264** non-free packages

```bash
PACKAGES="/var/tmp/isolation/packages"
SYSROOT="/var/tmp/isolation/sysroot"

cd "$PACKAGES"
rpm --root="$SYSROOT" --checksig "steam-1.0.0.87-4.fc45.x86_64.rpm"
# /var/tmp/isolation/packages/steam-1.0.0.87-4.fc45.x86_64.rpm: digests signatures OK

# Removed additional packages for my setup:
# geoclue2 avahi-glib avahi-libs cups-libs cups-filesystem ModemManager-glib from `/dev/shm/clones/fedora-setup/games/steam.zsh`
zsh /dev/shm/clones/fedora-setup/games/steam.zsh
```

- Installing Steam from rpm:

```bash
# Dry run (--test):
bwrap \
  --unshare-all \
  --uid 0 --gid 0 \
  --cap-add CAP_SYS_CHROOT \
  --bind "$SYSROOT" /sysroot \
  --ro-bind "$PACKAGES" /packages \
  --proc /proc --dev /dev \
  --ro-bind /usr /usr \
  --symlink usr/lib64 /lib64 \
  --clearenv \
  --setenv PATH /usr/bin:/bin \
  rpm --root="/sysroot" --test -ivh --nodeps --noscripts /packages/steam-1.0.0.87-4.fc45.x86_64.rpm

# Actual install:
bwrap \
  --unshare-all \
  --uid 0 --gid 0 \
  --cap-add CAP_SYS_CHROOT \
  --bind "$SYSROOT" /sysroot \
  --ro-bind "$PACKAGES" /packages \
  --proc /proc --dev /dev \
  --ro-bind /usr /usr \
  --symlink usr/lib64 /lib64 \
  --clearenv \
  --setenv PATH /usr/bin:/bin \
  rpm --root="/sysroot" -ivh --nodeps --noscripts /packages/steam-1.0.0.87-4.fc45.x86_64.rpm
# Verifying...                          ################################# [100%]
# Preparing...                          ################################# [100%]
# Updating / installing...
#    1:steam-1.0.0.87-4.fc45            ################################# [100%]
```

> [!CAUTION]
> This is not root permission and will not defend against a rogue actor:
```bash
bwrap \
  --unshare-all \
  --uid 0 --gid 0 \
  --cap-add CAP_SYS_CHROOT \
  --bind "$SYSROOT" /sysroot \
  --ro-bind "$PACKAGES" /packages \
  --proc /proc --dev /dev \
  --ro-bind /usr /usr \
  --symlink usr/lib64 /lib64 \
  --clearenv \
  --setenv PATH /usr/bin:/bin \
bash -c 'mkdir -p /sysroot/usr/share && touch /sysroot/usr/share/test && ls -ln /sysroot/usr/share/test'
# -rw-r--r--. 1 0 0 0 Dec 20 17:31 /sysroot/usr/share/test
bwrap \
  --unshare-all \
  --bind "$SYSROOT" /sysroot \
  --ro-bind "$PACKAGES" /packages \
  --proc /proc --dev /dev \
  --ro-bind /usr /usr \
  --symlink usr/lib64 /lib64 \
  --clearenv \
  --setenv PATH /usr/bin:/bin \
rm -fv /sysroot/usr/share/test
# removed '/sysroot/usr/share/test'
ls -ln "$SYSROOT"/usr/share/test
# ls: cannot access '/var/tmp/isolation/sysroot/usr/share/test': No such file or directory
```

> [!WARNING]
> Steam generates Breakpad minidumps (`.dmp`) and uploads them to Steam servers when network access is enabled (`--share-net`), even if server responses note them as discarded. Keep sensitive data out of the sandbox, use `--tmpfs /tmp` so dumps do not persist across runs, and avoid binding a host path to `/tmp` unless actively debugging crashes.

> [!TIP]
> Use `taskset -c 0-3` to limit number of CPUs for Steam and avoid collisions with / starvation of system.

> [!IMPORTANT]
> The order in `LD_LIBRARY_PATH "/sysroot/usr/lib64:/sysroot/usr/lib:/sysroot/lib:/sysroot/lib64:/usr/lib64:/main/usr/lib64:/usr/lib"` matters: Any sysroot override / main host libraries / sysroot i386 libraries required by Steam.

> [!IMPORTANT]
> This extra link may be required to let steam own isolation run games. If failing, game exit after 1 second and error log to bwrap console.

```bash
ls -alh --color=auto /var/tmp/isolation/sysroot/usr/lib64/libtinfo.so.6
ln -s /main/usr/lib64/libtinfo.so.6 /var/tmp/isolation/sysroot/usr/lib64/libtinfo.so.6
```

Steam bwrap invocation:

```bash
mkdir /var/tmp/isolation/sysroot/usr/share/X11
mkdir /var/tmp/isolation/sysroot/usr/share/xkeyboard-config-2
mkdir /var/tmp/isolation/sysroot/usr/share/glvnd
mkdir /var/tmp/isolation/sysroot/usr/share/drirc.d
mkdir /var/tmp/isolation/sysroot/usr/share/mime
mkdir /var/tmp/isolation/sysroot/usr/share/glycin-loaders
mkdir /var/tmp/isolation/sysroot/usr/share/pipewire
mkdir -p /var/tmp/isolation/output/steam/home

taskset -c 0-3 bwrap \
  --unshare-all \
  --share-net \
  --die-with-parent \
  --ro-bind /usr/lib64 /main/usr/lib64 \
  --symlink usr/bin /bin \
  --symlink usr/sbin /sbin \
  --symlink usr/lib /lib \
  --symlink usr/lib64 /lib64 \
  --dev /dev \
  --dev-bind /dev/dri /dev/dri \
  --proc /proc \
  --tmpfs /tmp \
  --tmpfs /run \
  --ro-bind /var/tmp/isolation/sysroot /sysroot \
  --ro-bind /run/systemd/resolve /run/systemd/resolve \
  --dir "$XDG_RUNTIME_DIR" \
  --ro-bind /sys /sys \
  --ro-bind /usr /usr \
  --ro-bind /var/tmp/isolation/sysroot/usr/lib /usr/lib \
  --ro-bind /var/tmp/isolation/sysroot/usr/lib64 /usr/lib64 \
  --ro-bind /var/tmp/isolation/sysroot/usr/share /usr/share \
  --ro-bind /usr/share/X11 /usr/share/X11 \
  --ro-bind /usr/share/xkeyboard-config-2 /usr/share/xkeyboard-config-2 \
  --ro-bind /usr/share/glvnd /usr/share/glvnd \
  --ro-bind /usr/share/drirc.d /usr/share/drirc.d \
  --ro-bind /usr/share/mime /usr/share/mime \
  --ro-bind /usr/share/glycin-loaders /usr/share/glycin-loaders \
  --ro-bind /usr/share/pipewire /usr/share/pipewire \
  --ro-bind /etc /etc \
  --ro-bind /usr/lib/locale /usr/lib/locale \
  --ro-bind /tmp/.X11-unix /tmp/.X11-unix \
  --ro-bind /usr/lib64/libgcc_s.so.1 /sysroot/usr/lib64/libgcc_s.so.1 \
  --bind /var/tmp/isolation/output/steam/home "$HOME" \
  --ro-bind "$XAUTHORITY" "$HOME/.Xauthority" \
  --ro-bind "$XDG_RUNTIME_DIR/$WAYLAND_DISPLAY" "$XDG_RUNTIME_DIR/$WAYLAND_DISPLAY" \
  --ro-bind "$XDG_RUNTIME_DIR/pipewire-0" "$XDG_RUNTIME_DIR/pipewire-0" \
  --ro-bind "$XDG_RUNTIME_DIR/pulse" "$XDG_RUNTIME_DIR/pulse" \
  --ro-bind "$XDG_RUNTIME_DIR/bus" "$XDG_RUNTIME_DIR/bus" \
  --clearenv \
  --setenv HOME "$HOME" \
  --setenv USER "$USER" \
  --setenv PATH /usr/bin:/bin:/sysroot/usr/bin \
  --setenv LD_LIBRARY_PATH "/sysroot/usr/lib64:/sysroot/usr/lib:/sysroot/lib:/sysroot/lib64:/usr/lib64:/main/usr/lib64:/usr/lib" \
  --setenv XDG_RUNTIME_DIR "$XDG_RUNTIME_DIR" \
  --setenv WAYLAND_DISPLAY "$WAYLAND_DISPLAY" \
  --setenv DBUS_SESSION_BUS_ADDRESS "$DBUS_SESSION_BUS_ADDRESS" \
  --setenv PIPEWIRE_REMOTE "pipewire-0" \
  --setenv PULSE_SERVER "unix:$XDG_RUNTIME_DIR/pulse/native" \
  --setenv DISPLAY "$DISPLAY" \
  --setenv XAUTHORITY "$HOME/.Xauthority" \
  --setenv GDK_BACKEND wayland \
  --setenv LIBGL_ALWAYS_SOFTWARE "1" \
  --setenv MESA_LOADER_DRIVER_OVERRIDE "llvmpipe" \
  --setenv GSK_RENDERER "gl" \
  --setenv LIBVA_DRIVER_NAME "none" \
  --setenv LANG "en_US.UTF-8" \
  --setenv LC_ALL "en_US.UTF-8" \
  --setenv GTK_MODULES "" \
  --setenv LP_NUM_THREADS "3" \
  bash /sysroot/usr/lib/steam/bin_steam.sh
```

> [!TIP]
> On GNOME Fedora 45, to avoid accidentally closing a game window (and losing unsaved progress), remove the default close button (no need to restart Steam—just save the game if applicable, close it, and reopen the game):
```bash
# To avoid the upper-right `x` button
gsettings set org.gnome.desktop.wm.preferences button-layout 'appmenu:minimize,maximize'
# To restore to default state:
gsettings reset org.gnome.desktop.wm.preferences button-layout
```
## Files vs. Folders on Bind Targets

When building minimal `bubblewrap` (`bwrap`) sysroots and bind-mounting subpaths, pre-create destination targets so their node type (regular file vs. directory) matches what you are binding:

> [!TIP]
> **Rule of thumb:** **`touch` for files, `mkdir -p` for folders.**

### Why Target Type Matters

* `bwrap` creates missing **parent directories** automatically when mounting a target path, but the **final (leaf) mount target** itself must already exist and match the source type.
* Binding a **directory** (`--bind` or `--ro-bind`) onto a non-existent leaf path fails if a file is expected or if an intermediate component is not a directory.
* Binding a **regular file** (such as an auth file, config file, or socket) onto a non-existent leaf path or onto a directory fails unless a regular file exists at the destination.
* Symlinks along a target path can introduce unexpected resolution behavior; verify destination paths are real files or directories rather than accidental symlinks.

### Pre-Creation Pattern Before `bwrap`

```bash
# Folders / directories -> mkdir -p
mkdir -p /var/tmp/isolation/output/steam/run/host/usr
mkdir -p /var/tmp/isolation/sysroot/usr/share/pipewire
# Files (when a source file is bound to a specific path) -> touch
touch /var/tmp/isolation/sysroot/lib/libgcc_s.so.1
```

### Quick Verification Checklist

Before file creation:
* Running `bwrap` before creating the target file fails because the mount target is missing or cannot be created on a read-only mount.

After file creation:
* `ls -alh --color=auto <target>` shows the regular file or directory at the destination.
* Running `bwrap` succeeds and exposes the bound path inside the namespace.

### Halls of Torment (Prelude)

Download from Steam.

On a CPU-only system, only 852x480 is available to allow minimal FPS.

Free demo available for `Steam OS + Linux`

```bash
ls -alh --color=auto "/var/tmp/isolation/output/steam/home/.local/share/Steam/steamapps/common/Halls of Torment Prelude"
```

```text
total 1.4G
1.3G Dec 14 10:57 HallsOfTorment_Demo.pck
 134 Dec 14 10:57 HallsOfTorment_Demo.sh
 71M Dec 14 10:57 HallsOfTorment_Demo.x86_64
375K Dec 14 10:56 libsteam_api.so
   7 Dec 14 10:56 steam_appid.txt
```

> [!NOTE]
> Directories named `ubuntu12_32` and `ubuntu12_64` under Steam's data path are normal on Fedora. They come from Valve's `scout` Steam Linux Runtime (originally built around Ubuntu 12.04) and stay contained inside the sandboxed `$HOME` bind (`/var/tmp/isolation/output/steam/home`).
