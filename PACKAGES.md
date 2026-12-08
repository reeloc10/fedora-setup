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
mkdir -p /var/tmp/isolation/sysroot
for F in *.rpm ; do echo $F ; rpm2cpio $F | cpio -idmv -D /var/tmp/isolation/sysroot ; done
```

> [!TIP]
> For a detailed use case of downloaded rpm content and isolated invocation, see [CLANG.md](https://github.com/reeloc10/fedora-setup/blob/main/CLANG.md)

# Examples

## pylint
```bash
dnf --setopt install_weak_deps=0 install pylint --downloadonly --assumeno | grep fc45 | cut -d" " -f 2 > pkgs
cat pkgs
# Verify pkgs file content
for F in `cat /dev/shm/pkgs ` ; do echo $F ; dnf --setopt fedora.metalink='https://mirrors.fedoraproject.org/metalink?repo=fedora-$releasever&arch=$basearch&protocol=https' --setopt updates.metalink='https://mirrors.fedoraproject.org/metalink?repo=updates-released-f$releasever&arch=$basearch&protocol=https' --setopt install_weak_deps=0 download $F ; done
rpm --checksig *.rpm
for F in *.rpm ; do echo $F ; rpm2cpio $F | cpio -idmv -D /var/tmp/isolation/sysroot ; done
```
- Invocation:
```bash
bwrap \
  --unshare-all \
  --dev /dev \
  --proc /proc \
  --tmpfs /tmp \
  --ro-bind /var/tmp/isolation/sysroot /sysroot \
  --ro-bind /usr/lib/python3.15 /usr/lib/python3.15 \
  --ro-bind /usr/lib64 /usr/lib64 \
  --ro-bind /lib64 /lib64 \
  --ro-bind /usr/bin /usr/bin \
  --ro-bind /bin /bin \
  --clearenv \
  --setenv PATH /sysroot/usr/bin:/bin \
  --setenv LD_LIBRARY_PATH /sysroot/usr/lib64 \
  --setenv PYTHONPATH /sysroot/usr/lib/python3.15/site-packages:/usr/lib/python3.15/site-packages \
  --setenv PYTHONNOUSERSITE 1 \
  --setenv HOME /tmp \
  /sysroot/usr/bin/pylint --help

bwrap \
  --unshare-all \
  --dev /dev \
  --proc /proc \
  --tmpfs /tmp \
  --ro-bind /var/tmp/isolation/sysroot /sysroot \
  --ro-bind /usr/lib/python3.15 /usr/lib/python3.15 \
  --ro-bind /usr/lib64 /usr/lib64 \
  --ro-bind /lib64 /lib64 \
  --ro-bind /usr/bin /usr/bin \
  --ro-bind /bin /bin \
  --ro-bind /dev/shm/clones/nvim-tiny-ide /code \
  --clearenv \
  --setenv PATH /sysroot/usr/bin:/bin \
  --setenv LD_LIBRARY_PATH /sysroot/usr/lib64 \
  --setenv PYTHONPATH /code:/sysroot/usr/lib/python3.15/site-packages:/usr/lib/python3.15/site-packages \
  --setenv PYTHONNOUSERSITE 1 \
  --setenv HOME /tmp \
  /sysroot/usr/bin/pylint -v --reports=y --score=y --persistent=n '/code/*.py'

# Your code has been rated at 9.65/10
# Checked 2 files/modules (/code/zls_json_test.py, /code/tiny_debugger.py), skipped 0 files/modules
```
