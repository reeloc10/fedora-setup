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

### 4. Reporting Results

#### Bugzilla [2488866](https://bugzilla.redhat.com/show_bug.cgi?id=2488866)
```txt
Tested advisory `https://bodhi.fedoraproject.org/updates/FEDORA-2026-338f6e8805`.

Although most of the extra dependencies have been removed, `blender` still pulls in `hiprt` (85.4 MiB, via `libhiprt64.so.3.0()(64bit)`) and `meshoptimizer` (347.3 KiB) as hard requirements even with `install_weak_deps=False`.

Submitted Karma: -1

AI assisted: Gemini
```

#### Bodhi [FEDORA-2026-338f6e8805](https://bodhi.fedoraproject.org/updates/FEDORA-2026-338f6e8805)
```txt
Although most of the extra dependencies have been removed, `blender` still pulls in `hiprt` (85.4 MiB) and `meshoptimizer` (347.3 KiB) as hard requirements even when `install_weak_deps=False` is set.

Hence, the verification check did not pass.

Submitted Karma: -1.

AI assisted: Gemini

Verification logs:

$ dnf --setopt=install_weak_deps=False install blender --assumeno --enablerepo=updates-testing --refresh --advisory=FEDORA-2026-338f6e8805
Updating and loading repositories:
 Fedora 45 - x86_64 - Test Updates                                                                                                                     100% |  47.7 KiB/s |  10.5 KiB |  00m00s
 Fedora 45 - x86_64 - Updates                                                                                                                          100% |  32.5 KiB/s |   6.7 KiB |  00m00s
 Fedora 45 - x86_64                                                                                                                                    100% |  49.7 KiB/s |  20.4 KiB |  00m00s
Repositories loaded.
Package "blender-1:5.2.2-7.fc45.x86_64" is already installed.

Package                                                          Arch           Version                                                          Repository                                Size
Upgrading:
 blender                                                         x86_64         1:5.3.0-7.fc45                                                   updates-testing                      288.6 MiB
   replacing blender                                             x86_64         1:5.2.2-7.fc45                                                   updates                              259.1 MiB
Installing dependencies:
 hiprt                                                           x86_64         0:3.0-4.4fea77f.fc45                                             fedora                                85.4 MiB
 meshoptimizer                                                   x86_64         0:1.3-1.fc45                                                     updates                              347.3 KiB

Transaction Summary:
 Installing:         2 packages
 Upgrading:          1 package
 Replacing:          1 package

Total size of inbound packages is 116 MiB. Need to download 116 MiB.
After this operation, 115 MiB extra will be used (install 374 MiB, remove 259 MiB).
Operation aborted by the user.

dnf repoquery --enablerepo=updates-testing --refresh --advisory=FEDORA-2026-338f6e8805 --setopt=install_weak_deps=False qi blender
Updating and loading repositories:
 Fedora 45 - x86_64 - Test Updates                                                                                                                     100% |  60.2 KiB/s |  10.5 KiB |  00m00s
 Fedora 45 - x86_64 - Updates                                                                                                                          100% |  41.0 KiB/s |   6.7 KiB |  00m00s
 Fedora 45 - x86_64                                                                                                                                    100% | 108.9 KiB/s |  20.4 KiB |  00m00s
Repositories loaded.
blender-1:5.3.0-7.fc45.x86_64

$ dnf repoquery --enablerepo=updates-testing --advisory=FEDORA-2026-338f6e8805 --setopt=install_weak_deps=False --requires blender | grep hip
Updating and loading repositories:
Last metadata expiration check: 0:09:49 ago on 2026-12-07 04:53:53.
Repositories loaded.
libhiprt64.so.3.0()(64bit)

$ dnf --enablerepo=updates-testing --setopt=install_weak_deps=False repoquery --arch x86_64 -i qi hiprt-3.0-4.4fea77f.fc45
Updating and loading repositories:
Last metadata expiration check: 0:07:29 ago on 2026-12-07 04:53:53.
Repositories loaded.
Name           : hiprt
Epoch          : 0
Version        : 3.0
Release        : 4.4fea77f.fc45
Architecture   : x86_64
Download size  : 3.2 MiB
Installed size : 85.4 MiB
Source         : hiprt-3.0-4.4fea77f.fc45.src.rpm
Repository     : fedora
Summary        : HIP Raytracing
URL            : https://github.com/GPUOpen-LibrariesAndSDKs/HIPRT
License        : Apache-2.0 AND BSD-3-Clause AND MIT AND NCSA
Description    : HIP RT is a ray tracing library for HIP, making it easy to write ray-tracing
               : applications in HIP. The APIs and library are designed to be minimal, lower
               : level, and simple to use and integrate into any existing HIP applications.
Vendor         : Fedora Project

$ dnf --enablerepo=updates-testing --setopt=install_weak_deps=False repoquery --arch x86_64 -i qi meshoptimizer-1.3-1.fc45
Updating and loading repositories:
Last metadata expiration check: 0:07:37 ago on 2026-12-07 04:53:53.
Repositories loaded.
Name           : meshoptimizer
Epoch          : 0
Version        : 1.3
Release        : 1.fc45
Architecture   : x86_64
Download size  : 149.0 KiB
Installed size : 347.3 KiB
Source         : meshoptimizer-1.3-1.fc45.src.rpm
Repository     : updates
Summary        : Mesh optimization library
URL            : https://meshoptimizer.org/
License        : MIT AND (MIT OR Unlicense)
Description    : meshoptimizer is a library that provides algorithms for optimizing meshes for
               : rendering efficiency. It includes vertex-cache, overdraw, and vertex-fetch
               : optimization, mesh simplification, generation of small mesh clusters, and
               : vertex and index buffer codecs.
Vendor         : Fedora Project
```

#### Bugzilla [2488866](https://bugzilla.redhat.com/show_bug.cgi?id=2488866) 2nd update

```txt
Retested advisory `https://bodhi.fedoraproject.org/updates/FEDORA-2026-338f6e8805` with `blender-1:5.3.1-1.fc45`.

`blender-1:5.3.1-1.fc45` still pulls in `hiprt` (85.4 MiB) and `meshoptimizer` (347.3 KiB) as hard requirements even with `install_weak_deps=False`.

Submitted Karma: -1.

AI assisted: Gemini
```

#### Bodhi [FEDORA-2026-338f6e8805](https://bodhi.fedoraproject.org/updates/FEDORA-2026-338f6e8805) 2nd update
```txt
Retested with `blender-1:5.3.1-1.fc45`.

`blender` still pulls in `hiprt` (85.4 MiB) and `meshoptimizer` (347.3 KiB) as hard requirements even when `install_weak_deps=False` is set.

Hence, the verification check did not pass.

Submitted Karma: -1.

AI assisted: Gemini

Verification logs:

$ dnf --setopt=install_weak_deps=False install blender --assumeno --enablerepo=updates-testing --refresh --advisory=FEDORA-2026-338f6e8805
...
Upgrading:
 blender                                                         x86_64         1:5.3.1-1.fc45                                                    updates-testing                      293.8 MiB
   replacing blender                                             x86_64         1:5.2.2-7.fc45                                                    updates                              259.1 MiB
Installing dependencies:
 hiprt                                                           x86_64         0:3.0-4.4fea77f.fc45                                              fedora                                85.4 MiB
 meshoptimizer                                                   x86_64         0:1.3-1.fc45                                                      updates                              347.3 KiB

Transaction Summary:
 Installing:         2 packages
 Upgrading:          1 package
 Replacing:          1 package

Total size of inbound packages is 119 MiB. Need to download 119 MiB.
After this operation, 120 MiB extra will be used (install 380 MiB, remove 259 MiB).

$ dnf repoquery --enablerepo=updates-testing --advisory=FEDORA-2026-338f6e8805 --setopt=install_weak_deps=False --requires blender-1:5.3.1-1.fc45.x86_64 | grep -E "hiprt|meshoptimizer"
...
libhiprt64.so.3.0()(64bit)
libmeshoptimizer.so.1()(64bit)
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
