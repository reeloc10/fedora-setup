# Simple rnnoise ladspa wrapper


> [!NOTE]
> Underline `rnnoise-devel` may have permissive BSD like license, allowing Apache-2.0 license for the wrapper.

> [!TIP]
> For better malloc dynamic detection, use -fsanitize=address -fno-sanitize-recover=all

## Enabling sanitize support

- Download and extract to sysroot:


```bash
dnf --setopt fedora.metalink='https://mirrors.fedoraproject.org/metalink?repo=fedora-$releasever&arch=$basearch&protocol=https' \
    --setopt updates.metalink='https://mirrors.fedoraproject.org/metalink?repo=updates-released-f$releasever&arch=$basearch&protocol=https' \
    download compiler-rt.x86_64

rpm --checksig *.rpm
# Expected: compiler-rt-23.1.6-1.fc45.x86_64.rpm: digests signatures OK

for F in *.rpm ; do echo $F ; rpm2cpio $F | cpio -idmv -D/var/tmp/isolation/sysroot ; done
```


```bash
bwrap \
  --unshare-all \
  --dev /dev \
  --proc /proc \
  --tmpfs /tmp \
  --ro-bind /var/tmp/isolation/sysroot /sysroot \
  --bind /var/tmp/isolation/packages/rnnnoise /rnnnoise \
  --ro-bind /usr/lib64 /usr/lib64 \
  --ro-bind /lib64 /lib64 \
  --clearenv \
  --setenv PATH /sysroot/usr/bin:/bin \
  --setenv LD_LIBRARY_PATH /sysroot/usr/lib64 \
  /sysroot/usr/bin/clang \
    --sysroot=/sysroot \
    -B/sysroot/usr/bin \
    -O2 -shared -fPIC -fvisibility=hidden \
    -fsanitize=address -fno-sanitize-recover=all \
    -Wall -Wextra \
    /rnnnoise/rnnoise_ladspa.c \
    -L/sysroot/usr/lib64 -lrnnoise \
    -o /rnnnoise/rnnoise_ladspa.so
```


# Use environment variable to point ardour. i will need to include systems library locatoin.
```bash
LADSPA_PATH="/usr/lib64/ladspa:/var/tmp/isolation/packages/rnnnoise"
```
