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
dnf ... install ... --downloadonly

# Verify OpenPGP signatures and payload digests before extraction
rpm --checksig *.rpm
# Expected: <package>.fc45.x86_64.rpm: digests signatures OK

# Unpack an RPM into a local staging root
mkdir -p /dev/shm/sysroot
rpm2cpio <package1>*.rpm | cpio -idmv /dev/shm/sysroot
```

> [!TIP]
> For a detailed use case of downloaded rpm content and isolated invocation, see [CLANG.md](https://github.com/reeloc10/fedora-setup/blob/main/CLANG.md)
