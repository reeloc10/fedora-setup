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

TODO

### Testing

TODO
