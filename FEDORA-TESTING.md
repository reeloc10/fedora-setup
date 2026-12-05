# Fedora `updates-testing` Mirror Propagation & Verification

## Mirror Sync Cadence

When Bodhi marks an advisory as `testing` (`date_pushed`), the package enters the staging pipeline, but public mirrors do not reflect it immediately:

1. **Master Compose (`bodhi-composer` / `pungi`):** Repository metadata (`repomd.xml`) for `updates-testing` is rebuilt on a roughly **24-hour batch cycle** (typically around `01:00–02:30 UTC`).
2. **MirrorManager Crawl & Regional `rsync`:** MirrorManager indexes updated mirrors on a scheduled sweep, while Tier-1 and Tier-2 regional mirrors sync via `rsync` every **2 to 24 hours**.

## Metalink Timestamp Structure

Querying the MirrorManager metalink XML returns three `<mm0:timestamp>` entries representing the active compose and two rolling fallback generations (`<alternates>`):

* **Primary (`<verification>`):** Current active `repomd.xml` generation served by synced mirrors.
* **Alternative `-1` (1st `<alternate>`):** Previous daily compose snapshot, retained so clients hitting slower Tier-2 mirrors still validate checksums cleanly during sync windows.
* **Alternative `-2` (2nd `<alternate>`):** Two compose cycles prior, acting as a second fallback buffer.

## Verification

### 1. Check Global Metalink Timestamp vs. Bodhi Push Time

Convert the advisory's Bodhi `date_pushed` UTC timestamp to Unix epoch and compare it against the primary `<mm0:timestamp>` in the metalink XML:

```bash
# Convert Bodhi push time (UTC) to epoch
date -u -d "2026-12-05 04:25:00" +%s

# Query global HTTPS metalink timestamps
python3 urllib_inspector.py "https://mirrors.fedoraproject.org/metalink?repo=updates-testing-f45&arch=x86_64&protocol=https&country=global" 2>/dev/shm/stderr_log | grep timestamp ; echo "update time: 1796444700"
```

Example output while mirrors are still on the previous cycle:

```xml
   <mm0:timestamp>1796349415</mm0:timestamp>
      <mm0:timestamp>1796264359</mm0:timestamp>
      <mm0:timestamp>1796229702</mm0:timestamp>
update time: 1796444700
```

Once the top `<mm0:timestamp>` is **greater than or equal to** the advisory push epoch (`1796444700`), the compose has propagated to public mirrors.

### 2. Check a Specific Endpoint Mirror Directly

To verify whether an individual mirror endpoint from the metalink `<url>` list has synced before MirrorManager updates its global index, inspect its `repomd.xml` headers or XML `<timestamp>` tags directly:

```bash
# Check HTTP `Last-Modified:` stderr metadata without downloading the full XML (no stdout output)
python3 urllib_inspector.py -X HEAD "https://fedora.mirror.wearetriple.com/linux/updates/testing/45/Everything/x86_64/repodata/repomd.xml"

# Or inspect the internal <timestamp> / <revision> inside repomd.xml
python3 urllib_inspector.py -s "https://fedora.mirror.wearetriple.com/linux/updates/testing/45/Everything/x86_64/repodata/repomd.xml" | grep -E "<timestamp>|<revision>"
```

### 3. Verify Package Resolution Locally (Unprivileged)

Once the metalink or target mirror passes the push epoch, verify dependency resolution without `sudo` or weak dependencies:

```bash
dnf --setopt=install_weak_deps=False install blender --assumeno --enablerepo=updates-testing --refresh --advisory=FEDORA-2026-338f6e8805
```

# Fedora Rawhide

## Verifying packages dependencies without installing Rawhide packages and without sudo privileges

- Verifying additional install footprint
```bash
dnf --setopt fedora.metalink='https://mirrors.fedoraproject.org/metalink?repo=fedora-$releasever&arch=$basearch&protocol=https' --setopt updates.metalink='https://mirrors.fedoraproject.org/metalink?repo=updates-released-f$releasever&arch=$basearch&protocol=https' download fedora-repos-rawhide

rpm --checksig *.rpm
# Expected: fedora-repos-rawhide-45-1.noarch.rpm: digests signatures OK

rpm2cpio fedora-repos-rawhide-45-1.noarch.rpm | cpio -idmv -D /var/tmp/isolation/sysroot2

dnf --setopt=reposdir=/var/tmp/isolation/sysroot2/usr/share/dnf5/repos.d --setopt install_weak_deps=0 repolist --all
# Expected:
# rawhide
# rawhide-debuginfo
# rawhide-source

dnf --setopt=reposdir=/var/tmp/isolation/sysroot2/usr/share/dnf5/repos.d --setopt install_weak_deps=0 --refresh --releasever=rawhide --enablerepo=rawhide install llama-cpp --downloadonly

Installing:
 llama-cpp                                                       x86_64         0:b12651-2.fc46                                                  rawhide                              303.8 MiB

...
# Pulls in rocm-hip
rocm-hip
...

Transaction Summary:
 Installing:        87 packages
 Upgrading:          3 packages
 Replacing:          3 packages

Total size of inbound packages is 2 GiB. Need to download 2 GiB.
After this operation, 5 GiB extra will be used (install 5 GiB, remove 53 MiB).
The operation will only download packages for the transaction.
Is this ok [y/N]: n
```

- Verifying required packages on a production system:

> [!TIP]
> No additional privileges required

```bash
dnf --setopt=reposdir=/var/tmp/isolation/sysroot2/usr/share/dnf5/repos.d --setopt install_weak_deps=0 --refresh --releasever=rawhide --enablerepo=rawhide repoquery --requires llama-cpp | grep vulkan

Updating and loading repositories:
 Fedora - Rawhide - Developmental packa 100% |  27.2 KiB/s |  10.5 KiB |  00m00s
Repositories loaded.
libvulkan.so.1()(64bit)
```
