# Package Query & Ephemeral Sysroots

Workflows for auditing RPM dependencies, inspecting ELF dynamic symbols, and testing compilation/runtime dependencies in user space without mutating the base Fedora 45 installation.

## 1. Repository & Dependency Auditing (`dnf`)

Query exact package dependencies and reverse dependencies before installing or downloading:

```bash
# List direct runtime dependencies of a package
dnf repoquery --requires --resolve <package>

# Check which installed packages depend on a target package
dnf repoquery --installed --whatrequires <package>

# Query HTTPS-only repository metalink configuration
dnf --dump-repo-config="fedora updates" | grep metalink
```

> [!WARNING]
> Verify you are using the same defined urls with `&protocol=https` addition. Failing to do so may point your query to undefined urls.

> [!NOTE]
> `update` url has 'f' before `$releasever`
> $releasever is not resolved in the output ; dnf will resolve it later.

```bash
# HTTPS-only repository verification
dnf --setopt fedora.metalink='https://mirrors.fedoraproject.org/metalink?repo=fedora-$releasever&arch=$basearch&protocol=https' --setopt updates.metalink='https://mirrors.fedoraproject.org/metalink?repo=updates-released-f$releasever&arch=$basearch&protocol=https' --dump-repo-config="fedora updates" | grep metalink

# Command line override: adding protocol=https
dnf --setopt fedora.metalink='https://mirrors.fedoraproject.org/metalink?repo=fedora-$releasever&arch=$basearch&protocol=https' --setopt updates.metalink='https://mirrors.fedoraproject.org/metalink?repo=updates-released-f$releasever&arch=$basearch&protocol=https' ...
```

## 2. Ephemeral Package Extraction (`dnf download` + `rpm2cpio`)

Fetch raw `.rpm` archives, verify their OpenPGP signatures, and unpack them into an isolated directory in `/dev/shm` to test headers, toolchains, or runtime binaries without touching `/usr` or the RPM database:

```bash
# Download raw RPMs without root or system installation
dnf download <package1> <package2>

# Verify OpenPGP signatures and payload digests before extraction
rpm --checksig *.rpm
# Expected: <package>.fc45.x86_64.rpm: digests signatures OK

# Unpack an RPM into a local staging root
mkdir -p /dev/shm/sysroot
rpm2cpio <package1>*.rpm | cpio -idmv /dev/shm/sysroot
```

### Using an Extracted Toolchain & Sysroot

Point `clang` and `ld.so` directly at your extracted sysroot for standalone compilation and execution:

```bash
# Compile against extracted headers and libraries
/dev/shm/sysroot/usr/bin/clang \
  --sysroot=/dev/shm/sysroot \
  -I/dev/shm/sysroot/usr/include \
  -B/dev/shm/sysroot/usr/bin \
  <source.c> -o /dev/shm/a.out

# Run binaries against extracted shared libraries
LD_LIBRARY_PATH=/dev/shm/sysroot/usr/lib64 /dev/shm/sysroot/usr/bin/<binary>
```

## 3. ELF & Dynamic Symbol Inspection

Inspect missing shared libraries (`DT_NEEDED`), dynamic symbols, and symbol versions on stripped Fedora binaries:

```bash
# Check resolved and missing shared library paths
LD_LIBRARY_PATH=./usr/lib64 ldd ./usr/bin/<binary>

# List direct NEEDED library SONAMEs
readelf -d ./usr/bin/<binary> | grep NEEDED

# List undefined dynamic symbols (use -D because .symtab is stripped)
nm -D -u ./usr/bin/<binary>

# Inspect dynamic symbols with version tags (e.g., @@VER)
readelf --dyn-syms -W ./usr/bin/<binary> | grep UND
```

## 4. Minimal Shared Library Stubs (`ld.so` Bypass)

> [!NOTE]
> Zero-byte placeholder files (`touch libfoo.so.1`) fail at load time with `file too short` because `ld.so` requires a valid ELF header.

To bypass non-critical hardware/backend shared libraries during CPU-only testing, compile a minimal shared object matching the expected `SONAME`:

```c
// File: stub.c
// SPDX-License-Identifier: Apache-2.0
// Copyright 2026 reeloc10

#include <stdio.h>

int target_init_symbol(void) {
    fprintf(stderr, "[stub] target_init_symbol called -> returning failure\n");
    return -1;
}
```

```bash
clang -shared -fPIC -Wl,-soname,libtarget.so.1 stub.c -o ./usr/lib64/libtarget.so.1
LD_LIBRARY_PATH=./usr/lib64 ./usr/bin/<binary>
```
