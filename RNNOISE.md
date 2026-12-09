# Simple rnnoise lv2 wrapper


> [!NOTE]
> Underlying `rnnoise-devel` may have permissive BSD like license, allowing Apache-2.0 license for the wrapper.

> [!TIP]
> For better malloc dynamic detection, use `-fsanitize=address -fno-sanitize-recover=all`

> [!CAUTION]
> It will work for binaries in the sysroot
> If disconnected from the sysroot, you may experience: `__asan_report_load4 undefined symbol`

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

- Required pckages to add to sysroot installation:

```bash
lv2-1.18.10-5.fc45.x86_64.rpm
lv2-devel-1.18.10-5.fc45.x86_64.rpm
rnnoise-0.2-5.fc45.x86_64.rpm
rnnoise-devel-0.2-5.fc45.x86_64.rpm
speex-1.2.0-22.fc45.x86_64.rpm
speex-devel-1.2.0-22.fc45.x86_64.rpm
speexdsp-1.2.1-11.fc45.x86_64.rpm
speexdsp-devel-1.2.1-11.fc45.x86_64.rpm
```


```bash

mkdir -p /var/tmp/isolation/packages/lv2/reeloc-denoisers.lv2

ln -s /usr/lib64/librnnoise.so.0.4.1 /var/tmp/isolation/sysroot/usr/lib64/librnnoise.so.0.4.1

bwrap \
  --unshare-all \
  --dev /dev \
  --proc /proc \
  --tmpfs /tmp \
  --ro-bind /var/tmp/isolation/sysroot /sysroot \
  --ro-bind /lib64 /sysroot/lib64 \
  --ro-bind /dev/shm/clones/fedora-setup /origin \
  --bind /var/tmp/isolation/packages/lv2/reeloc-denoisers.lv2 /lv2 \
  --ro-bind /usr/lib64 /usr/lib64 \
  --ro-bind /lib64 /lib64 \
  --clearenv \
  --setenv PATH /sysroot/usr/bin:/bin \
  --setenv LD_LIBRARY_PATH /sysroot/usr/lib64 \
  /sysroot/usr/bin/clang \
    --sysroot=/sysroot \
    -B/sysroot/usr/bin \
    -O2 -shared -fPIC -fvisibility=hidden \
    -Wall -Wextra \
    /origin/rnnoise_lv2.c \
    -L/sysroot/usr/lib64 -lrnnoise \
    -o /lv2/rnnoise_lv2.so

ls -alhtr --color=auto /var/tmp/isolation/sysroot/usr/lib64/libspeexds*
# lrwxrwxrwx. /var/tmp/isolation/sysroot/usr/lib64/libspeexdsp.so -> libspeexdsp.so.1.5.2
F=libspeexdsp.so.1.5.2 && ln -s /usr/lib64/$F /var/tmp/isolation/sysroot/usr/lib64/$F

bwrap \
  --unshare-all \
  --dev /dev \
  --proc /proc \
  --tmpfs /tmp \
  --ro-bind /var/tmp/isolation/sysroot /sysroot \
  --ro-bind /lib64 /sysroot/lib64 \
  --ro-bind /dev/shm/clones/fedora-setup /origin \
  --bind /var/tmp/isolation/packages/lv2/reeloc-denoisers.lv2 /lv2 \
  --ro-bind /usr/lib64 /usr/lib64 \
  --ro-bind /lib64 /lib64 \
  --clearenv \
  --setenv PATH /sysroot/usr/bin:/bin \
  --setenv LD_LIBRARY_PATH /sysroot/usr/lib64 \
  /sysroot/usr/bin/clang \
    --sysroot=/sysroot \
    -B/sysroot/usr/bin \
    -O2 -shared -fPIC -fvisibility=hidden \
    -Wall -Wextra \
    /origin/speex_lv2.c \
    -L/sysroot/usr/lib64 -lspeexdsp \
    -o /lv2/speex_lv2.so

cp /dev/shm/clones/fedora-setup/*.ttl /var/tmp/isolation/packages/lv2/reeloc-denoisers.lv2
ls -ah --color=auto /var/tmp/isolation/packages/lv2/reeloc-denoisers.lv2
# .  ..  manifest.ttl  rnnoise_lv2.so  rnnoise_lv2.ttl  speex_lv2.so  speex_lv2.ttl
```

See [LV2_README.md](https://github.com/reeloc10/fedora-setup/blob/main/LV2_README.md) for more details.

## Debugging

```bash
bwrap \
  --unshare-all \
  --dev /dev \
  --proc /proc \
  --tmpfs /tmp \
  --ro-bind /var/tmp/isolation/sysroot /sysroot \
  --ro-bind /var/tmp/isolation/sysroot/var/tmp /sysroot/var/tmp \
  --ro-bind /usr/lib64 /usr/lib64 \
  --ro-bind /lib64 /lib64 \
  --clearenv \
  --setenv PATH /sysroot/usr/bin:/bin \
  --setenv LD_LIBRARY_PATH /sysroot/usr/lib64 \
  --ro-bind /dev/shm/rnnoise /rnnnoise /sysroot//usr/bin/nm <so file> | grep <descriptor>
```

# Additional audio filters available in Fedora for sysroot

```bash
# Resolve package + dependency names into pkgs (review pkgs before downloading)
dnf --setopt=install_weak_deps=0 \
  --setopt=fedora.metalink='https://mirrors.fedoraproject.org/metalink?repo=fedora-$releasever&arch=$basearch&protocol=https' \
  --setopt=updates.metalink='https://mirrors.fedoraproject.org/metalink?repo=updates-released-f$releasever&arch=$basearch&protocol=https' \
  install lv2-EQ10Q-plugins lv2-x42-plugins lv2-ir-plugins lv2-mdala-plugins lv2-abGate --downloadonly --assumeno | grep fc45 | cut -d" " -f 2 > pkgs
cat pkgs

for F in `cat pkgs ` ; do echo $F ; dnf --setopt fedora.metalink='https://mirrors.fedoraproject.org/metalink?repo=fedora-$releasever&arch=$basearch&protocol=https' --setopt updates.metalink='https://mirrors.fedoraproject.org/metalink?repo=updates-released-f$releasever&arch=$basearch&protocol=https' --setopt install_weak_deps=0 download --arch=x86_64 --arch=noarch $F ; done
rpm --checksig *.rpm
for F in *.rpm ; do echo $F ; rpm2cpio $F | cpio -idmv -D /var/tmp/isolation/sysroot ; done
```

# Running in Ardour

> [!TIP]
> Use `General -> Path` to configure saves location to /sessions
> Requires Ardour restart to take effect

> [!TIP]
> LV2_PATH `"/usr/lib64/lv2:/lv2"` points Ardour to /lv2 mount for additional filters

- Prepare rw folders if missing
```bash
mkdir -p /var/tmp/ardour-sandbox/{config,sessions}
```

> [!TIP]
> To reduce audio dropouts (xruns) under software rendering, consider temporarily increasing the PipeWire buffer quantum to `2048` frames (note that this raises live monitoring latency and applies globally to PipeWire):
```bash
# Get global PipeWire quantum to restore later
OLD_QUANTUM=$(pw-metadata -n settings 0 clock.force-quantum | grep -oP "value:'\K[^']+")
echo "OLD_QUANTUM=${OLD_QUANTUM}"

# Set PipeWire buffer quantum to 2048 frames
pw-metadata -n settings 0 clock.force-quantum 2048

# Restore previous quantum or clear forced override when finished
pw-metadata -n settings 0 clock.force-quantum "${OLD_QUANTUM:-0}"
```

- Invoke Ardour in a sandbox
```bash
bwrap \
  --unshare-all \
  --die-with-parent \
  --dev /dev \
  --proc /proc \
  --tmpfs /tmp \
  --tmpfs /run \
  --dir "$XDG_RUNTIME_DIR" \
  --ro-bind /usr /usr \
  --ro-bind /lib64 /lib64 \
  --ro-bind /etc /etc \
  --ro-bind /tmp/.X11-unix /tmp/.X11-unix \
  --ro-bind "$XAUTHORITY" /home/twitch1/.Xauthority \
  --ro-bind /var/tmp/isolation/packages/lv2 /lv2 \
  --ro-bind /var/tmp/isolation/sysroot/usr /sysroot/usr \
  --bind /var/tmp/ardour-sandbox/config /home/twitch1/.config/ardour9 \
  --bind /var/tmp/ardour-sandbox/sessions /sessions \
  --ro-bind "$XDG_RUNTIME_DIR/$WAYLAND_DISPLAY" "$XDG_RUNTIME_DIR/$WAYLAND_DISPLAY" \
  --ro-bind "$XDG_RUNTIME_DIR/pipewire-0" "$XDG_RUNTIME_DIR/pipewire-0" \
  --clearenv \
  --setenv HOME /home/twitch1 \
  --setenv USER twitch1 \
  --setenv PATH /usr/bin:/bin \
  --setenv XDG_RUNTIME_DIR "$XDG_RUNTIME_DIR" \
  --setenv WAYLAND_DISPLAY "$WAYLAND_DISPLAY" \
  --setenv DISPLAY "$DISPLAY" \
  --setenv XAUTHORITY /home/twitch1/.Xauthority \
  --setenv GDK_BACKEND wayland \
  --setenv GSK_RENDERER gl \
  --setenv LV2_PATH "/usr/lib64/lv2:/lv2:/sysroot/usr/lib64/lv2" \
  /usr/bin/ardour9 -d
```
