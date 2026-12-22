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

> [!CAUTION]
> Use a dedicated sysroot for clamav to isolate clamav install noise from other packages.

* **Sysroot:** Dedicated extracted RPM directory (`/var/tmp/isolation/sysroot-clamav`)
* **Signatures:** Provided by `clamav-data.noarch`
* **Targets:** Mounted read-only (`--ro-bind`) into `bwrap` during scans

## Setup (`init_clamav.zsh`)

1. Pull `clamav` (and `clamav-data` for offline definitions) without installing weak dependencies or enabling system services.
2. Extract RPMs into the dedicated ClamAV sysroot using the common extractor flow.
3. Verify the binary resolves cleanly inside the sysroot before running offline scans.

> **Network note:** Initial signature database downloads (`main.cvd`, `daily.cvd`, `bytecode.cvd`) pull a few hundred MiB. Update only when needed if working under a network quota.

## Usage (`scan_clam.zsh`)

Run against a specific directory or file rather than scanning the entire root filesystem:

```zsh
./scan_clam.zsh /path/to/target
```

### Sandboxing Rules

* Use `--unshare-all` by default during `clamscan` (drop network access for offline scans).
* Bind the scan target read-only (`--ro-bind`).
* Database origin is `clamav-data-1.4.7-1.fc45.noarch`, avoiding network access and less scrutinized `freshclam` signature updates.
* Do not run `clamd` or add systemd timers/units unless explicitly needed.

## Verification

* Confirm no `clamav` packages are installed on the base system (`rpm -qa '*clam*'`).
* Confirm `scan_clam.zsh` exits cleanly.

### Example Output (`WaveView`)

```zsh
zsh /dev/shm/clones/fedora-setup/scan_clam.zsh
```

```text
----------- SCAN SUMMARY -----------
Known viruses: 3628278
Engine version: 1.4.7
Scanned directories: 81
Scanned files: 232
Infected files: 0
Data scanned: 2.98 MB
Data read: 1.47 MB (ratio 2.03:1)
Time: 13.175 sec (0 m 13 s)
```

* Expect the `LibClamAV Warning: The virus database is older than 7 days!` banner when relying on static `clamav-data` RPM definitions instead of `freshclam`.
* Output log is written to `/var/tmp/isolation/output/clamav/clamscan.log`.

## Future Scanners

Additional on-demand scanners can be added here as separate sysroots following the same `init_<tool>.zsh` / `scan_<tool>.zsh` pattern.
