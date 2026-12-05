# Isolated Firefox Sandbox Reference Manual (`bwrap` + `/var/tmp`)

This manual details the methodology for running a significantly more isolated, reduced telemetry Firefox instance on Linux using Bubblewrap (`bwrap`). The design helps prevent leakage of host session cookies or browsing history, avoids RAM exhaustion by staging temporary profiles in `/var/tmp` instead of `/dev/shm`, and runs natively in dark mode without exposing your host D-Bus session.

---

## 1. Master Profile Preparation (One-Time Setup)

> [!IMPORTANT]
> - This manual assumes you have prepared a master profile you feel comfortable using in sandboxing.
> - It should have your privacy configurations without active sessions (i.e., no active [www.google.com](https://www.google.com) session).

> [!CAUTION]
> When copying a profile through the Firefox UI, ensure you have **only a single blank tab open with no URL** and no additional tabs or windows active. Copying a profile while multiple tabs are open may trigger multiple tabs invocations.

1. **Prepare a Clean Tab:**
   Open a single blank tab with no URL and close all other tabs and windows.
2. **Create New Profile:**
   At **Settings -> General -> Profiles**, copy your clean master profile to a sandbox profile. Complete the copy sequence by renaming the profile (e.g., `Profile 3`), and close Firefox.
3. **Configure Dark Theme & Privacy Overrides:**
   Open the new profile, navigate to **Settings -> Extensions & Themes -> Themes -> Dark** (which sets `extensions.activeThemeID` in `prefs.js`), apply your preferred privacy settings, and close Firefox completely.

### *Verification:*
- Confirm your master profile directory exists under `~/.config/mozilla/firefox/` and launches with minimal syntax warnings in the terminal.
- Confirm browsing to [https://www.google.com](https://www.google.com) loads without an existing session.

---

## 2. Ephemeral Sandbox Staging Script

Before each launch, stage a fresh, disposable copy of your master profile into `/var/tmp` so that any cookies, cache, or history generated during the session vanish when wiped.

### Prerequisite: Clean and Re-populate Sandbox Directory

Inspect your available profiles to select the template you want to stage:
```bash
ls -alhtr ~/.config/mozilla/firefox/
```

Check whether a previous sandbox directory exists:
```bash
ls -alhtr /var/tmp/ff-sandbox
# If missing, no need to delete.
```

> [!WARNING]
> If you wish to preserve `/var/tmp/ff-sandbox` profile information, do not continue.

```bash
rm -rf /var/tmp/ff-sandbox
```

Now `/var/tmp/ff-sandbox` is clear to re-populate from your template profile:
```bash
mkdir -p /var/tmp/ff-sandbox/profile
cp -rv ~/.config/mozilla/firefox/*."Profile 3"/* /var/tmp/ff-sandbox/profile/
```

### *Verification:*
- Run `ls -la /var/tmp/ff-sandbox/profile/prefs.js` to verify `prefs.js` is present in `/var/tmp`.

### Execution: Launch Isolated Firefox via `bwrap`
Execute the sandboxed instance with namespace unsharing, Wayland socket passthrough, and crash/telemetry environment variables disabled:
```bash
bwrap \
  --ro-bind /usr /usr \
  --ro-bind /lib /lib \
  --ro-bind /lib64 /lib64 \
  --ro-bind /bin /bin \
  --ro-bind /sbin /sbin \
  --ro-bind /etc/resolv.conf /etc/resolv.conf \
  --ro-bind /etc/ssl /etc/ssl \
  --ro-bind /etc/pki /etc/pki \
  --ro-bind /etc/fonts /etc/fonts \
  --proc /proc \
  --dev /dev \
  --tmpfs /tmp \
  --tmpfs /run \
  --dir "$XDG_RUNTIME_DIR" \
  --ro-bind "$XDG_RUNTIME_DIR/$WAYLAND_DISPLAY" "$XDG_RUNTIME_DIR/$WAYLAND_DISPLAY" \
  --bind /var/tmp/ff-sandbox /var/tmp/ff-sandbox \
  --setenv MOZ_CRASHREPORTER_DISABLE 1 \
  --setenv MOZ_TELEMETRY_REPORTING 0 \
  --unshare-ipc \
  --unshare-pid \
  --new-session \
  --die-with-parent \
  /usr/bin/firefox --no-remote --profile /var/tmp/ff-sandbox/profile
```

### *Verification & Terminal Behavior:*
- Confirm Firefox opens in dark mode and file pickers show only the sandboxed filesystem view.

> **Note on Accessibility Warnings:** You may observe the following warning on stderr during startup:
> ```text
> [Parent 2, Main Thread] WARNING: Failed to create DBus proxy for org.a11y.Bus: Could not connect: No such file or directory
> ```
> **Plausible Cause:** This warning appears to originate from Firefox's internal toolkit initialization routine (`toolkit/xre/nsSigHandlers.cpp`) attempting to reach out to the accessibility bus over D-Bus. Because the host session D-Bus socket remains completely unmounted inside the container for isolation, this call fails. It is generally harmless, purely cosmetic, and does not impact security isolation or browser functionality.

---

## 3. Architecture & Security Design

| Component / Flag | Purpose | Security / Resource Benefit |
| :--- | :--- | :--- |
| **`/var/tmp/ff-sandbox`** | Profile storage backing | Keeps heavy browser disk cache, shader caches, and local storage off RAM-constrained `/dev/shm`. |
| **`--no-remote`** | IPC isolation argument | Forces Firefox to start as a standalone process, preventing inter-instance tab injection or session merging with host browsers. |
| **`--setenv MOZ_CRASHREPORTER_DISABLE 1`** | Crash reporter override | Disables Firefox's built-in crash report submission prompt and handler. |
| **`--setenv MOZ_TELEMETRY_REPORTING 0`** | Telemetry reporting flag | Signals Firefox to disable standard telemetry reporting channels at runtime. |
| **`--unshare-ipc` / `--unshare-pid`** | Namespace isolation | Isolates process and IPC namespaces from the host operating system. |

---

## 4. References & Related Resources

### Suspected / Ambiguous Sites & Repositories
* [Hugging Face IBM Granite Organization](https://huggingface.co/ibm-granite) — Official Hugging Face hub hosting Granite model weights, though caution and verification of model cards/checksums are advised when pulling untrusted external weights.

> [!CAUTION]
> **Repository Ambiguity & Vagueness Warning:**
> * [IBM Granite Community GitHub Organization](https://github.com/ibm-granite-community) — This namespace, `ibm-granite-community`, hosts community-driven cookbooks and tutorials under The AI Alliance. Because it operates as an open-source community hub rather than a formal, commercially supported enterprise product repository, users may exercise supply-chain vigilance (verifying DCO sign-offs, cryptographic commit signatures, and pull request maintainers) before executing code or notebooks from external contributors.
