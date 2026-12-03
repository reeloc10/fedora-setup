# Creating an isolated clang environment

Required rpms:

> [!NOTE]
> With download flow, there is no dependency check.
> No redundant rpms are used, yet one needs to collect the minimal closure manually.
> Assuming download and rpm check on every RPM.

```bash
binutils-2.47-1.fc45.x86_64.rpm
clang-23.1.6-1.fc45.x86_64.rpm
clang-libs-23.1.6-1.fc45.x86_64.rpm
gcc-16.2.1-3.fc45.x86_64.rpm
glibc-2.44-2.fc45.x86_64.rpm
glibc-devel-2.44-2.fc45.x86_64.rpm
kernel-headers-7.3.3-300.fc45.x86_64.rpm
libgcc-16.2.1-3.fc45.x86_64.rpm
libstdc++-16.2.1-3.fc45.x86_64.rpm
libstdc++-devel-16.2.1-3.fc45.x86_64.rpm
libxcrypt-4.5.2-4.fc45.x86_64.rpm
libxcrypt-devel-4.5.2-4.fc45.x86_64.rpm
```

> [!NOTE]
> Assuming extract destination /dev/shm/sysroot

```bash
for F in *.rpm ; do echo $F ; rpm2cpio $F | cpio -idmv -D /dev/shm/sysroot ; done
```

Manual soft links:

> [!CAUTION]
> This loop generates symlinks containing hardcoded absolute paths (`/dev/shm/sysroot/...`). This may be adequate for ephemeral, short-lived sysroots in `/dev/shm` and will break if the sysroot directory is relocated.

```bash
for F in /dev/shm/sysroot/usr/lib64/libc*.so*  /dev/shm/sysroot/usr/lib64/ld-linux*.so* ; do echo $F ; ln -sn $F /dev/shm/sysroot/lib64/`basename $F` ; done
```

Compilation command:

```bash
/dev/shm/sysroot/usr/bin/clang --sysroot=/dev/shm/sysroot -B/dev/shm/sysroot/usr/bin /dev/shm/main.c -o /dev/shm/test_bin
```
