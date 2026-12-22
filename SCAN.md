# SCAN.md

Malware and integrity scanning inside an isolated, extracted RPM sysroot on Fedora 45. Keeping scanners out of the host/VM base system avoids permanent background daemons, extra dependencies, and broad filesystem access.

## Scanners

* **ClamAV** (on-demand CLI scanning via `clamscan`, no `clamd` daemon)

## Scripts

| Script | Purpose |
| :--- | :--- |
| `init_clamav.zsh` | Fetches ClamAV RPMs and extracts them into a dedicated sysroot |
| `scan_clam.zsh` | Runs `clamscan` inside a `bubblewrap` (`bwrap`) sandbox against a target path |

## Layout

* **Sysroot:** Dedicated extracted RPM directory (separate from base system and other app sysroots)
* **Signatures:** Kept inside the sysroot/data directory so `freshclam` updates never touch `/var/lib/clamav` on the host
* **Targets:** Mounted read-only (`--ro-bind`) into `bwrap` during scans

## Setup (`init_clamav.zsh`)

1. Pull `clamav` (and `clamav-freshclam` if updating definitions) without installing weak dependencies or enabling system services.
2. Extract RPMs into the dedicated ClamAV sysroot using the common extractor flow.
3. Verify the binary resolves cleanly inside the sysroot before running signature updates.

> **Network note:** Initial signature database downloads (`main.cvd`, `daily.cvd`, `bytecode.cvd`) pull a few hundred MiB. Update only when needed if working under a network quota.

## Usage (`scan_clam.zsh`)

Run against a specific directory or file rather than scanning the entire root filesystem:

```zsh
./scan_clam.zsh /path/to/target
```

### Sandboxing Rules

* Use `--unshare-all` by default during `clamscan` (drop network access for offline scans).
* Bind the scan target read-only (`--ro-bind`).
* Only allow network access inside `bwrap` when explicitly running `freshclam` to update signatures.
* Do not run `clamd` or add systemd timers/units unless explicitly needed.

## Verification

* Confirm no `clamav` packages are installed on the base system (`rpm -qa '*clam*'`).
* Confirm `scan_clam.zsh` exits cleanly on a harmless test directory and flags a test file if verified with EICAR.

## Future Scanners

Additional on-demand scanners can be added here as separate sysroots following the same `init_<tool>.zsh` / `scan_<tool>.zsh` pattern.
