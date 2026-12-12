# Games On Fedora 45

## Quake3

> [!CAUTION]
> Failed - `quake3-demo` invokes `AutoDL.py` to fetch external demo `.pk3` data files over the network, while `bwrap` runs with `--unshare-all` (no `--share-net`) and no pre-staged `.pk3` assets in `baseq3`. Additionally, `quake3` and `quake3-demo` resolved to `.fc43` packages alongside `.fc45` dependencies on Fedora 45, which may indicate older/unrebuilt packaging.

```bash
bwrap \
  --unshare-all \
  --die-with-parent \
  --dev /dev \
  --proc /proc \
  --tmpfs /tmp \
  --tmpfs /run \
  --ro-bind /var/tmp/isolation/sysroot /sysroot \
  --ro-bind /run/systemd/resolve /run/systemd/resolve \
  --dir "$XDG_RUNTIME_DIR" \
  --ro-bind /usr /usr \
  --ro-bind /lib64 /lib64 \
  --ro-bind /etc /etc \
  --ro-bind /tmp/.X11-unix /tmp/.X11-unix \
  --bind /var/tmp/obs-sandbox/output "$HOME" \
  --ro-bind "$XAUTHORITY" "$HOME/.Xauthority" \
  --ro-bind "$XDG_RUNTIME_DIR/$WAYLAND_DISPLAY" "$XDG_RUNTIME_DIR/$WAYLAND_DISPLAY" \
  --ro-bind "$XDG_RUNTIME_DIR/pipewire-0" "$XDG_RUNTIME_DIR/pipewire-0" \
  --ro-bind "$XDG_RUNTIME_DIR/pulse" "$XDG_RUNTIME_DIR/pulse" \
  --ro-bind "$XDG_RUNTIME_DIR/bus" "$XDG_RUNTIME_DIR/bus" \
  --clearenv \
  --setenv HOME "$HOME" \
  --setenv USER "$USER" \
  --setenv PATH /usr/bin:/bin:/sysroot/usr/bin \
  --setenv XDG_RUNTIME_DIR "$XDG_RUNTIME_DIR" \
  --setenv WAYLAND_DISPLAY "$WAYLAND_DISPLAY" \
  --setenv DBUS_SESSION_BUS_ADDRESS "$DBUS_SESSION_BUS_ADDRESS" \
  --setenv PIPEWIRE_REMOTE "pipewire-0" \
  --setenv PULSE_SERVER "unix:$XDG_RUNTIME_DIR/pulse/native" \
  --setenv DISPLAY "$DISPLAY" \
  --setenv XAUTHORITY "$HOME/.Xauthority" \
  --setenv GDK_BACKEND wayland \
  --setenv QT_QPA_PLATFORM wayland \
  --setenv PYTHONPATH "/sysroot/usr/lib/python3.15/site-packages:/sysroot/usr/lib64/python3.15/site-packages:/sysroot/usr/lib/python3/site-packages" \
  quake3-demo
```
