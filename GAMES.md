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
  --bind /var/tmp/isolation/output/quake3 "$HOME" \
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

## 0ad

> [!NOTE]
> Playable with lowered graphics settings - `pyrogenesis` (`0.28.0`) runs inside the isolated `bwrap` sandbox without `--share-net` by loading `libmozjs-128.so.0` from `/sysroot/usr/lib64`, mounting `/sysroot/usr/share/0ad` over `/usr/share/0ad` alongside host `/usr/share` data (`X11`, `xkeyboard-config-2`, `glvnd`, `drirc.d`, `mime`, `glycin-loaders`), and forcing software GL via `llvmpipe`. Fullscreen mode grabs input (`Alt+Tab` switches windows).

> [!NOTE]
> Playable map found in matches section

```bash
# If missing:
mkdir /var/tmp/isolation/sysroot/usr/share/X11
mkdir /var/tmp/isolation/sysroot/usr/share/xkeyboard-config-2
mkdir /var/tmp/isolation/sysroot/usr/share/glvnd
mkdir /var/tmp/isolation/sysroot/usr/share/drirc.d
mkdir /var/tmp/isolation/sysroot/usr/share/mime
mkdir /var/tmp/isolation/sysroot/usr/share/glycin-loaders
mkdir /var/tmp/isolation/sysroot/usr/share/pipewire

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
  --ro-bind /var/tmp/isolation/sysroot/usr/share /usr/share \
  --ro-bind /usr/share/X11 /usr/share/X11 \
  --ro-bind /usr/share/xkeyboard-config-2 /usr/share/xkeyboard-config-2 \
  --ro-bind /usr/share/glvnd /usr/share/glvnd \
  --ro-bind /usr/share/drirc.d /usr/share/drirc.d \
  --ro-bind /usr/share/mime /usr/share/mime \
  --ro-bind /usr/share/pipewire /usr/share/pipewire \
  --ro-bind /usr/share/glycin-loaders /usr/share/glycin-loaders \
  --ro-bind /lib64 /lib64 \
  --ro-bind /etc /etc \
  --ro-bind /tmp/.X11-unix /tmp/.X11-unix \
  --bind /var/tmp/isolation/output/0ad "$HOME" \
  --ro-bind "$XAUTHORITY" "$HOME/.Xauthority" \
  --ro-bind "$XDG_RUNTIME_DIR/$WAYLAND_DISPLAY" "$XDG_RUNTIME_DIR/$WAYLAND_DISPLAY" \
  --ro-bind "$XDG_RUNTIME_DIR/pipewire-0" "$XDG_RUNTIME_DIR/pipewire-0" \
  --ro-bind "$XDG_RUNTIME_DIR/pulse" "$XDG_RUNTIME_DIR/pulse" \
  --ro-bind "$XDG_RUNTIME_DIR/bus" "$XDG_RUNTIME_DIR/bus" \
  --clearenv \
  --setenv HOME "$HOME" \
  --setenv USER "$USER" \
  --setenv PATH /usr/bin:/bin:/sysroot/usr/bin \
  --setenv LD_LIBRARY_PATH "/sysroot/usr/lib64" \
  --setenv XDG_RUNTIME_DIR "$XDG_RUNTIME_DIR" \
  --setenv WAYLAND_DISPLAY "$WAYLAND_DISPLAY" \
  --setenv DBUS_SESSION_BUS_ADDRESS "$DBUS_SESSION_BUS_ADDRESS" \
  --setenv PIPEWIRE_REMOTE "pipewire-0" \
  --setenv PULSE_SERVER "unix:$XDG_RUNTIME_DIR/pulse/native" \
  --setenv DISPLAY "$DISPLAY" \
  --setenv XAUTHORITY "$HOME/.Xauthority" \
  --setenv GDK_BACKEND wayland \
  --setenv QT_QPA_PLATFORM wayland \
  --setenv LIBGL_ALWAYS_SOFTWARE "1" \
  --setenv MESA_LOADER_DRIVER_OVERRIDE "llvmpipe" \
  --setenv GSK_RENDERER "gl" \
  0ad -conf=windowed:true -xres=960 -yres=720
```

## CardManager

> [!NOTE]
> Network play waived.

- `CardManager` (`3-38.fc45.noarch`) may be a collectible card game client from the network.

## Critical Mass

> [!WARNING]
> Not playable in this sandbox setup - `critter` (`1.5-43.fc45.x86_64`) initializes audio (`Audio ON` with `/usr/share/pipewire` bound) and renders in `640x480x32` via `llvmpipe` and a per-game `$HOME` (`/var/tmp/isolation/output/critter`), but mouse and keyboard input grab requires `Alt+Tab` to release and pressing `Enter` exits the game rather than starting play.

```bash
mkdir /var/tmp/isolation/sysroot/usr/share/X11
mkdir /var/tmp/isolation/sysroot/usr/share/xkeyboard-config-2
mkdir /var/tmp/isolation/sysroot/usr/share/glvnd
mkdir /var/tmp/isolation/sysroot/usr/share/drirc.d
mkdir /var/tmp/isolation/sysroot/usr/share/mime
mkdir /var/tmp/isolation/sysroot/usr/share/glycin-loaders
mkdir /var/tmp/isolation/sysroot/usr/share/pipewire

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
  --ro-bind /var/tmp/isolation/sysroot/usr/share /usr/share \
  --ro-bind /usr/share/X11 /usr/share/X11 \
  --ro-bind /usr/share/xkeyboard-config-2 /usr/share/xkeyboard-config-2 \
  --ro-bind /usr/share/glvnd /usr/share/glvnd \
  --ro-bind /usr/share/drirc.d /usr/share/drirc.d \
  --ro-bind /usr/share/mime /usr/share/mime \
  --ro-bind /usr/share/glycin-loaders /usr/share/glycin-loaders \
  --ro-bind /usr/share/pipewire /usr/share/pipewire \
  --ro-bind /lib64 /lib64 \
  --ro-bind /etc /etc \
  --ro-bind /tmp/.X11-unix /tmp/.X11-unix \
  --bind /var/tmp/isolation/output/critter "$HOME" \
  --ro-bind "$XAUTHORITY" "$HOME/.Xauthority" \
  --ro-bind "$XDG_RUNTIME_DIR/$WAYLAND_DISPLAY" "$XDG_RUNTIME_DIR/$WAYLAND_DISPLAY" \
  --ro-bind "$XDG_RUNTIME_DIR/pipewire-0" "$XDG_RUNTIME_DIR/pipewire-0" \
  --ro-bind "$XDG_RUNTIME_DIR/pulse" "$XDG_RUNTIME_DIR/pulse" \
  --ro-bind "$XDG_RUNTIME_DIR/bus" "$XDG_RUNTIME_DIR/bus" \
  --clearenv \
  --setenv HOME "$HOME" \
  --setenv USER "$USER" \
  --setenv PATH /usr/bin:/bin:/sysroot/usr/bin \
  --setenv LD_LIBRARY_PATH "/sysroot/usr/lib64" \
  --setenv XDG_RUNTIME_DIR "$XDG_RUNTIME_DIR" \
  --setenv WAYLAND_DISPLAY "$WAYLAND_DISPLAY" \
  --setenv DBUS_SESSION_BUS_ADDRESS "$DBUS_SESSION_BUS_ADDRESS" \
  --setenv PIPEWIRE_REMOTE "pipewire-0" \
  --setenv PULSE_SERVER "unix:$XDG_RUNTIME_DIR/pulse/native" \
  --setenv DISPLAY "$DISPLAY" \
  --setenv XAUTHORITY "$HOME/.Xauthority" \
  --setenv GDK_BACKEND wayland \
  --setenv QT_QPA_PLATFORM wayland \
  --setenv LIBGL_ALWAYS_SOFTWARE "1" \
  --setenv MESA_LOADER_DRIVER_OVERRIDE "llvmpipe" \
  --setenv GSK_RENDERER "gl" \
  --setenv SDL_VIDEO_X11_DGAMOUSE "0" \
  --setenv SDL_MOUSE_RELATIVE "0" \
  critter
```

## Cdogs

> [!WARNING]
> **May try to join network without explicit permission** - hence running in isolated environment keeps it confined. `cdogs-sdl` (`0.7.3-20.fc45.x86_64`) launches with `SDL2_image`, `SDL2_mixer`, and `enet` bound to `/var/tmp/isolation/output/cdogs`, loads `campaign/dogfight` with local player `UID(0)`, and has basic retro 2D graphics, but attempts LAN/server discovery (`TryScanHost(): Failed to scan for server`) without explicit network/local-only approval inside the isolated network namespace.
> Retro 2D shoot-'em-up roughlike game

> [!TIP]
> Keyboard: arrow keys to move, `x/s/z` for weapons

```bash
mkdir /var/tmp/isolation/sysroot/usr/share/X11
mkdir /var/tmp/isolation/sysroot/usr/share/xkeyboard-config-2
mkdir /var/tmp/isolation/sysroot/usr/share/glvnd
mkdir /var/tmp/isolation/sysroot/usr/share/drirc.d
mkdir /var/tmp/isolation/sysroot/usr/share/mime
mkdir /var/tmp/isolation/sysroot/usr/share/glycin-loaders
mkdir /var/tmp/isolation/sysroot/usr/share/pipewire
mkdir -p /var/tmp/isolation/output/cdogs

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
  --ro-bind /var/tmp/isolation/sysroot/usr/share /usr/share \
  --ro-bind /usr/share/X11 /usr/share/X11 \
  --ro-bind /usr/share/xkeyboard-config-2 /usr/share/xkeyboard-config-2 \
  --ro-bind /usr/share/glvnd /usr/share/glvnd \
  --ro-bind /usr/share/drirc.d /usr/share/drirc.d \
  --ro-bind /usr/share/mime /usr/share/mime \
  --ro-bind /usr/share/glycin-loaders /usr/share/glycin-loaders \
  --ro-bind /usr/share/pipewire /usr/share/pipewire \
  --ro-bind /lib64 /lib64 \
  --ro-bind /etc /etc \
  --ro-bind /tmp/.X11-unix /tmp/.X11-unix \
  --bind /var/tmp/isolation/output/cdogs "$HOME" \
  --ro-bind "$XAUTHORITY" "$HOME/.Xauthority" \
  --ro-bind "$XDG_RUNTIME_DIR/$WAYLAND_DISPLAY" "$XDG_RUNTIME_DIR/$WAYLAND_DISPLAY" \
  --ro-bind "$XDG_RUNTIME_DIR/pipewire-0" "$XDG_RUNTIME_DIR/pipewire-0" \
  --ro-bind "$XDG_RUNTIME_DIR/pulse" "$XDG_RUNTIME_DIR/pulse" \
  --ro-bind "$XDG_RUNTIME_DIR/bus" "$XDG_RUNTIME_DIR/bus" \
  --clearenv \
  --setenv HOME "$HOME" \
  --setenv USER "$USER" \
  --setenv PATH /usr/bin:/bin:/sysroot/usr/bin \
  --setenv LD_LIBRARY_PATH "/sysroot/usr/lib64" \
  --setenv XDG_RUNTIME_DIR "$XDG_RUNTIME_DIR" \
  --setenv WAYLAND_DISPLAY "$WAYLAND_DISPLAY" \
  --setenv DBUS_SESSION_BUS_ADDRESS "$DBUS_SESSION_BUS_ADDRESS" \
  --setenv PIPEWIRE_REMOTE "pipewire-0" \
  --setenv PULSE_SERVER "unix:$XDG_RUNTIME_DIR/pulse/native" \
  --setenv DISPLAY "$DISPLAY" \
  --setenv XAUTHORITY "$HOME/.Xauthority" \
  --setenv GDK_BACKEND wayland \
  --setenv QT_QPA_PLATFORM wayland \
  --setenv LIBGL_ALWAYS_SOFTWARE "1" \
  --setenv MESA_LOADER_DRIVER_OVERRIDE "llvmpipe" \
  --setenv GSK_RENDERER "gl" \
  --setenv SDL_VIDEO_X11_DGAMOUSE "0" \
  --setenv SDL_MOUSE_RELATIVE "0" \
  cdogs-sdl
```

## KoboDeluxe

> [!NOTE]
> Seems to be GPLv2 license (`COPYING` in `KoboDeluxe`), retro 2D shoot-'em-up spaceship arcade game.

> [!TIP]
> `mkdir -p /var/tmp/isolation/output/kobodl/kobo/scores` to avoid **failure to save player profile**

Controls:
- Arrow keys to move, Ctrl to fire

```bash
mkdir /var/tmp/isolation/sysroot/usr/share/X11
mkdir /var/tmp/isolation/sysroot/usr/share/xkeyboard-config-2
mkdir /var/tmp/isolation/sysroot/usr/share/glvnd
mkdir /var/tmp/isolation/sysroot/usr/share/drirc.d
mkdir /var/tmp/isolation/sysroot/usr/share/mime
mkdir /var/tmp/isolation/sysroot/usr/share/glycin-loaders
mkdir /var/tmp/isolation/sysroot/usr/share/pipewire
mkdir -p /var/tmp/isolation/output/kobodl/kobo/scores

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
  --ro-bind /var/tmp/isolation/sysroot/usr/share /usr/share \
  --ro-bind /usr/share/X11 /usr/share/X11 \
  --ro-bind /usr/share/xkeyboard-config-2 /usr/share/xkeyboard-config-2 \
  --ro-bind /usr/share/glvnd /usr/share/glvnd \
  --ro-bind /usr/share/drirc.d /usr/share/drirc.d \
  --ro-bind /usr/share/mime /usr/share/mime \
  --ro-bind /usr/share/glycin-loaders /usr/share/glycin-loaders \
  --ro-bind /usr/share/pipewire /usr/share/pipewire \
  --ro-bind /lib64 /lib64 \
  --ro-bind /etc /etc \
  --ro-bind /tmp/.X11-unix /tmp/.X11-unix \
  --bind /var/tmp/isolation/output/kobodl "$HOME" \
  --ro-bind "$XAUTHORITY" "$HOME/.Xauthority" \
  --ro-bind "$XDG_RUNTIME_DIR/$WAYLAND_DISPLAY" "$XDG_RUNTIME_DIR/$WAYLAND_DISPLAY" \
  --ro-bind "$XDG_RUNTIME_DIR/pipewire-0" "$XDG_RUNTIME_DIR/pipewire-0" \
  --ro-bind "$XDG_RUNTIME_DIR/pulse" "$XDG_RUNTIME_DIR/pulse" \
  --ro-bind "$XDG_RUNTIME_DIR/bus" "$XDG_RUNTIME_DIR/bus" \
  --clearenv \
  --setenv HOME "$HOME" \
  --setenv USER "$USER" \
  --setenv PATH /usr/bin:/bin:/sysroot/usr/bin \
  --setenv LD_LIBRARY_PATH "/sysroot/usr/lib64" \
  --setenv XDG_RUNTIME_DIR "$XDG_RUNTIME_DIR" \
  --setenv WAYLAND_DISPLAY "$WAYLAND_DISPLAY" \
  --setenv DBUS_SESSION_BUS_ADDRESS "$DBUS_SESSION_BUS_ADDRESS" \
  --setenv PIPEWIRE_REMOTE "pipewire-0" \
  --setenv PULSE_SERVER "unix:$XDG_RUNTIME_DIR/pulse/native" \
  --setenv DISPLAY "$DISPLAY" \
  --setenv XAUTHORITY "$HOME/.Xauthority" \
  --setenv GDK_BACKEND wayland \
  --setenv QT_QPA_PLATFORM wayland \
  --setenv LIBGL_ALWAYS_SOFTWARE "1" \
  --setenv MESA_LOADER_DRIVER_OVERRIDE "llvmpipe" \
  --setenv GSK_RENDERER "gl" \
  --setenv SDL_VIDEO_X11_DGAMOUSE "0" \
  --setenv SDL_MOUSE_RELATIVE "0" \
  kobodl -nofullscreen -files "$HOME/kobo" -scores "$HOME/kobo/scores" -width 960 -height 720
```

## Maelstrom

Controls:
- Arrow keys to move, Ctrl to fire

> [!NOTE]
> Retro 2D graphics.

```bash
mkdir /var/tmp/isolation/sysroot/usr/share/X11
mkdir /var/tmp/isolation/sysroot/usr/share/xkeyboard-config-2
mkdir /var/tmp/isolation/sysroot/usr/share/glvnd
mkdir /var/tmp/isolation/sysroot/usr/share/drirc.d
mkdir /var/tmp/isolation/sysroot/usr/share/mime
mkdir /var/tmp/isolation/sysroot/usr/share/glycin-loaders
mkdir /var/tmp/isolation/sysroot/usr/share/pipewire
mkdir -p /var/tmp/isolation/output/mealstrom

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
  --ro-bind /var/tmp/isolation/sysroot/usr/share /usr/share \
  --ro-bind /usr/share/X11 /usr/share/X11 \
  --ro-bind /usr/share/xkeyboard-config-2 /usr/share/xkeyboard-config-2 \
  --ro-bind /usr/share/glvnd /usr/share/glvnd \
  --ro-bind /usr/share/drirc.d /usr/share/drirc.d \
  --ro-bind /usr/share/mime /usr/share/mime \
  --ro-bind /usr/share/glycin-loaders /usr/share/glycin-loaders \
  --ro-bind /usr/share/pipewire /usr/share/pipewire \
  --ro-bind /lib64 /lib64 \
  --ro-bind /etc /etc \
  --ro-bind /tmp/.X11-unix /tmp/.X11-unix \
  --bind /var/tmp/isolation/output/mealstrom "$HOME" \
  --ro-bind "$XAUTHORITY" "$HOME/.Xauthority" \
  --ro-bind "$XDG_RUNTIME_DIR/$WAYLAND_DISPLAY" "$XDG_RUNTIME_DIR/$WAYLAND_DISPLAY" \
  --ro-bind "$XDG_RUNTIME_DIR/pipewire-0" "$XDG_RUNTIME_DIR/pipewire-0" \
  --ro-bind "$XDG_RUNTIME_DIR/pulse" "$XDG_RUNTIME_DIR/pulse" \
  --ro-bind "$XDG_RUNTIME_DIR/bus" "$XDG_RUNTIME_DIR/bus" \
  --clearenv \
  --setenv HOME "$HOME" \
  --setenv USER "$USER" \
  --setenv PATH /usr/bin:/bin:/sysroot/usr/bin \
  --setenv LD_LIBRARY_PATH "/sysroot/usr/lib64" \
  --setenv XDG_RUNTIME_DIR "$XDG_RUNTIME_DIR" \
  --setenv WAYLAND_DISPLAY "$WAYLAND_DISPLAY" \
  --setenv DBUS_SESSION_BUS_ADDRESS "$DBUS_SESSION_BUS_ADDRESS" \
  --setenv PIPEWIRE_REMOTE "pipewire-0" \
  --setenv PULSE_SERVER "unix:$XDG_RUNTIME_DIR/pulse/native" \
  --setenv DISPLAY "$DISPLAY" \
  --setenv XAUTHORITY "$HOME/.Xauthority" \
  --setenv GDK_BACKEND wayland \
  --setenv QT_QPA_PLATFORM wayland \
  --setenv LIBGL_ALWAYS_SOFTWARE "1" \
  --setenv MESA_LOADER_DRIVER_OVERRIDE "llvmpipe" \
  --setenv GSK_RENDERER "gl" \
  --setenv SDL_VIDEO_X11_DGAMOUSE "0" \
  --setenv SDL_MOUSE_RELATIVE "0" \
  Maelstrom  --windowed --geometry 960x720
```

## Ri-Li

Controls:
- Arrows

> [!NOTE]
> Children level train snake like game

```bash
mkdir /var/tmp/isolation/sysroot/usr/share/X11
mkdir /var/tmp/isolation/sysroot/usr/share/xkeyboard-config-2
mkdir /var/tmp/isolation/sysroot/usr/share/glvnd
mkdir /var/tmp/isolation/sysroot/usr/share/drirc.d
mkdir /var/tmp/isolation/sysroot/usr/share/mime
mkdir /var/tmp/isolation/sysroot/usr/share/glycin-loaders
mkdir /var/tmp/isolation/sysroot/usr/share/pipewire
mkdir -p /var/tmp/isolation/output/ri_li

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
  --ro-bind /var/tmp/isolation/sysroot/usr/share /usr/share \
  --ro-bind /usr/share/X11 /usr/share/X11 \
  --ro-bind /usr/share/xkeyboard-config-2 /usr/share/xkeyboard-config-2 \
  --ro-bind /usr/share/glvnd /usr/share/glvnd \
  --ro-bind /usr/share/drirc.d /usr/share/drirc.d \
  --ro-bind /usr/share/mime /usr/share/mime \
  --ro-bind /usr/share/glycin-loaders /usr/share/glycin-loaders \
  --ro-bind /usr/share/pipewire /usr/share/pipewire \
  --ro-bind /lib64 /lib64 \
  --ro-bind /etc /etc \
  --ro-bind /tmp/.X11-unix /tmp/.X11-unix \
  --bind /var/tmp/isolation/output/ri_li "$HOME" \
  --ro-bind "$XAUTHORITY" "$HOME/.Xauthority" \
  --ro-bind "$XDG_RUNTIME_DIR/$WAYLAND_DISPLAY" "$XDG_RUNTIME_DIR/$WAYLAND_DISPLAY" \
  --ro-bind "$XDG_RUNTIME_DIR/pipewire-0" "$XDG_RUNTIME_DIR/pipewire-0" \
  --ro-bind "$XDG_RUNTIME_DIR/pulse" "$XDG_RUNTIME_DIR/pulse" \
  --ro-bind "$XDG_RUNTIME_DIR/bus" "$XDG_RUNTIME_DIR/bus" \
  --clearenv \
  --setenv HOME "$HOME" \
  --setenv USER "$USER" \
  --setenv PATH /usr/bin:/bin:/sysroot/usr/bin \
  --setenv LD_LIBRARY_PATH "/sysroot/usr/lib64" \
  --setenv XDG_RUNTIME_DIR "$XDG_RUNTIME_DIR" \
  --setenv WAYLAND_DISPLAY "$WAYLAND_DISPLAY" \
  --setenv DBUS_SESSION_BUS_ADDRESS "$DBUS_SESSION_BUS_ADDRESS" \
  --setenv PIPEWIRE_REMOTE "pipewire-0" \
  --setenv PULSE_SERVER "unix:$XDG_RUNTIME_DIR/pulse/native" \
  --setenv DISPLAY "$DISPLAY" \
  --setenv XAUTHORITY "$HOME/.Xauthority" \
  --setenv GDK_BACKEND wayland \
  --setenv QT_QPA_PLATFORM wayland \
  --setenv LIBGL_ALWAYS_SOFTWARE "1" \
  --setenv MESA_LOADER_DRIVER_OVERRIDE "llvmpipe" \
  --setenv GSK_RENDERER "gl" \
  --setenv SDL_VIDEO_X11_DGAMOUSE "0" \
  --setenv SDL_MOUSE_RELATIVE "0" \
  Ri_li
```

## Alex4

> [!WARNING]
> Waived in this sandbox setup - GPL-licensed `alex4` (`1.0-49.fc45.x86_64`) fails graphics mode entry with X11 `MIT-SHM` under `--unshare-all`'s isolated IPC namespace.

```bash
mkdir /var/tmp/isolation/sysroot/usr/share/X11
mkdir /var/tmp/isolation/sysroot/usr/share/xkeyboard-config-2
mkdir /var/tmp/isolation/sysroot/usr/share/glvnd
mkdir /var/tmp/isolation/sysroot/usr/share/drirc.d
mkdir /var/tmp/isolation/sysroot/usr/share/mime
mkdir /var/tmp/isolation/sysroot/usr/share/glycin-loaders
mkdir /var/tmp/isolation/sysroot/usr/share/pipewire
mkdir -p /var/tmp/isolation/output/alex4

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
  --ro-bind /var/tmp/isolation/sysroot/usr/share /usr/share \
  --ro-bind /usr/share/X11 /usr/share/X11 \
  --ro-bind /usr/share/xkeyboard-config-2 /usr/share/xkeyboard-config-2 \
  --ro-bind /usr/share/glvnd /usr/share/glvnd \
  --ro-bind /usr/share/drirc.d /usr/share/drirc.d \
  --ro-bind /usr/share/mime /usr/share/mime \
  --ro-bind /usr/share/glycin-loaders /usr/share/glycin-loaders \
  --ro-bind /usr/share/pipewire /usr/share/pipewire \
  --ro-bind /lib64 /lib64 \
  --ro-bind /etc /etc \
  --ro-bind /tmp/.X11-unix /tmp/.X11-unix \
  --bind /var/tmp/isolation/output/alex4 "$HOME" \
  --ro-bind "$XAUTHORITY" "$HOME/.Xauthority" \
  --ro-bind "$XDG_RUNTIME_DIR/$WAYLAND_DISPLAY" "$XDG_RUNTIME_DIR/$WAYLAND_DISPLAY" \
  --ro-bind "$XDG_RUNTIME_DIR/pipewire-0" "$XDG_RUNTIME_DIR/pipewire-0" \
  --ro-bind "$XDG_RUNTIME_DIR/pulse" "$XDG_RUNTIME_DIR/pulse" \
  --ro-bind "$XDG_RUNTIME_DIR/bus" "$XDG_RUNTIME_DIR/bus" \
  --clearenv \
  --setenv HOME "$HOME" \
  --setenv USER "$USER" \
  --setenv PATH /usr/bin:/bin:/sysroot/usr/bin \
  --setenv LD_LIBRARY_PATH "/sysroot/usr/lib64" \
  --setenv XDG_RUNTIME_DIR "$XDG_RUNTIME_DIR" \
  --setenv WAYLAND_DISPLAY "$WAYLAND_DISPLAY" \
  --setenv DBUS_SESSION_BUS_ADDRESS "$DBUS_SESSION_BUS_ADDRESS" \
  --setenv PIPEWIRE_REMOTE "pipewire-0" \
  --setenv PULSE_SERVER "unix:$XDG_RUNTIME_DIR/pulse/native" \
  --setenv DISPLAY "$DISPLAY" \
  --setenv XAUTHORITY "$HOME/.Xauthority" \
  --setenv GDK_BACKEND wayland \
  --setenv QT_QPA_PLATFORM wayland \
  --setenv LIBGL_ALWAYS_SOFTWARE "1" \
  --setenv MESA_LOADER_DRIVER_OVERRIDE "llvmpipe" \
  --setenv GSK_RENDERER "gl" \
  alex4
```

## Alienarena

> [!WARNING]
> Trying to connect to server implicitly - confined using `--unshare-all`'s isolated network namespace.

Controls:
- Arrows to turn, `wasd` to move.

```bash
mkdir /var/tmp/isolation/sysroot/usr/share/X11
mkdir /var/tmp/isolation/sysroot/usr/share/xkeyboard-config-2
mkdir /var/tmp/isolation/sysroot/usr/share/glvnd
mkdir /var/tmp/isolation/sysroot/usr/share/drirc.d
mkdir /var/tmp/isolation/sysroot/usr/share/mime
mkdir /var/tmp/isolation/sysroot/usr/share/glycin-loaders
mkdir /var/tmp/isolation/sysroot/usr/share/pipewire
mkdir -p /var/tmp/isolation/output/alienarena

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
  --ro-bind /var/tmp/isolation/sysroot/usr/share /usr/share \
  --ro-bind /usr/share/X11 /usr/share/X11 \
  --ro-bind /usr/share/xkeyboard-config-2 /usr/share/xkeyboard-config-2 \
  --ro-bind /usr/share/glvnd /usr/share/glvnd \
  --ro-bind /usr/share/drirc.d /usr/share/drirc.d \
  --ro-bind /usr/share/mime /usr/share/mime \
  --ro-bind /usr/share/glycin-loaders /usr/share/glycin-loaders \
  --ro-bind /usr/share/pipewire /usr/share/pipewire \
  --ro-bind /lib64 /lib64 \
  --ro-bind /etc /etc \
  --ro-bind /tmp/.X11-unix /tmp/.X11-unix \
  --bind /var/tmp/isolation/output/alienarena "$HOME" \
  --ro-bind "$XAUTHORITY" "$HOME/.Xauthority" \
  --ro-bind "$XDG_RUNTIME_DIR/$WAYLAND_DISPLAY" "$XDG_RUNTIME_DIR/$WAYLAND_DISPLAY" \
  --ro-bind "$XDG_RUNTIME_DIR/pipewire-0" "$XDG_RUNTIME_DIR/pipewire-0" \
  --ro-bind "$XDG_RUNTIME_DIR/pulse" "$XDG_RUNTIME_DIR/pulse" \
  --ro-bind "$XDG_RUNTIME_DIR/bus" "$XDG_RUNTIME_DIR/bus" \
  --clearenv \
  --setenv HOME "$HOME" \
  --setenv USER "$USER" \
  --setenv PATH /usr/bin:/bin:/sysroot/usr/bin \
  --setenv LD_LIBRARY_PATH "/sysroot/usr/lib64" \
  --setenv XDG_RUNTIME_DIR "$XDG_RUNTIME_DIR" \
  --setenv WAYLAND_DISPLAY "$WAYLAND_DISPLAY" \
  --setenv DBUS_SESSION_BUS_ADDRESS "$DBUS_SESSION_BUS_ADDRESS" \
  --setenv PIPEWIRE_REMOTE "pipewire-0" \
  --setenv PULSE_SERVER "unix:$XDG_RUNTIME_DIR/pulse/native" \
  --setenv DISPLAY "$DISPLAY" \
  --setenv XAUTHORITY "$HOME/.Xauthority" \
  --setenv GDK_BACKEND wayland \
  --setenv QT_QPA_PLATFORM wayland \
  --setenv LIBGL_ALWAYS_SOFTWARE "1" \
  --setenv MESA_LOADER_DRIVER_OVERRIDE "llvmpipe" \
  --setenv GSK_RENDERER "gl" \
  alienarena +set vid_fullscreen 0 +set gl_mode -1 +set vid_width 960 +set vid_height 720
```

## Alienblaster

- Nice aerial shoot-'em-up 2D game, GPL licensed.
- Short campaign mode.

> [!TIP]
> Toggling windowed mode via undocumented `F5` or `alt-tab` to switch windows. Even not in full screen mode, one may need `alt-tab` to focus other windows.

Controls:
- Arrows to move, Left Ctrl / Shift / Alt for weapons

Setting volume:
```bash
# While alienblaster is running (PipeWire node IDs are dynamic per session)
wpctl status | grep -E "alienblaster.bin *$"
# 152. alienblaster.bin

# wpctl set-volume <id> 0.7
wpctl set-volume 152 0.7
```

```bash
mkdir /var/tmp/isolation/sysroot/usr/share/X11
mkdir /var/tmp/isolation/sysroot/usr/share/xkeyboard-config-2
mkdir /var/tmp/isolation/sysroot/usr/share/glvnd
mkdir /var/tmp/isolation/sysroot/usr/share/drirc.d
mkdir /var/tmp/isolation/sysroot/usr/share/mime
mkdir /var/tmp/isolation/sysroot/usr/share/glycin-loaders
mkdir /var/tmp/isolation/sysroot/usr/share/pipewire
mkdir -p /var/tmp/isolation/output/alienblaster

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
  --ro-bind /var/tmp/isolation/sysroot/usr/share /usr/share \
  --ro-bind /usr/share/X11 /usr/share/X11 \
  --ro-bind /usr/share/xkeyboard-config-2 /usr/share/xkeyboard-config-2 \
  --ro-bind /usr/share/glvnd /usr/share/glvnd \
  --ro-bind /usr/share/drirc.d /usr/share/drirc.d \
  --ro-bind /usr/share/mime /usr/share/mime \
  --ro-bind /usr/share/glycin-loaders /usr/share/glycin-loaders \
  --ro-bind /usr/share/pipewire /usr/share/pipewire \
  --ro-bind /lib64 /lib64 \
  --ro-bind /etc /etc \
  --ro-bind /tmp/.X11-unix /tmp/.X11-unix \
  --bind /var/tmp/isolation/output/alienblaster "$HOME" \
  --ro-bind "$XAUTHORITY" "$HOME/.Xauthority" \
  --ro-bind "$XDG_RUNTIME_DIR/$WAYLAND_DISPLAY" "$XDG_RUNTIME_DIR/$WAYLAND_DISPLAY" \
  --ro-bind "$XDG_RUNTIME_DIR/pipewire-0" "$XDG_RUNTIME_DIR/pipewire-0" \
  --ro-bind "$XDG_RUNTIME_DIR/pulse" "$XDG_RUNTIME_DIR/pulse" \
  --ro-bind "$XDG_RUNTIME_DIR/bus" "$XDG_RUNTIME_DIR/bus" \
  --clearenv \
  --setenv HOME "$HOME" \
  --setenv USER "$USER" \
  --setenv PATH /usr/bin:/bin:/sysroot/usr/bin \
  --setenv LD_LIBRARY_PATH "/sysroot/usr/lib64" \
  --setenv XDG_RUNTIME_DIR "$XDG_RUNTIME_DIR" \
  --setenv WAYLAND_DISPLAY "$WAYLAND_DISPLAY" \
  --setenv DBUS_SESSION_BUS_ADDRESS "$DBUS_SESSION_BUS_ADDRESS" \
  --setenv PIPEWIRE_REMOTE "pipewire-0" \
  --setenv PULSE_SERVER "unix:$XDG_RUNTIME_DIR/pulse/native" \
  --setenv DISPLAY "$DISPLAY" \
  --setenv XAUTHORITY "$HOME/.Xauthority" \
  --setenv GDK_BACKEND wayland \
  --setenv QT_QPA_PLATFORM wayland \
  --setenv LIBGL_ALWAYS_SOFTWARE "1" \
  --setenv MESA_LOADER_DRIVER_OVERRIDE "llvmpipe" \
  --setenv GSK_RENDERER "gl" \
  alienblaster
```

## Apricots

> [!WARNING]
> 2D simple graphics and seems outdated. Failed to send keyboard.

```bash
mkdir /var/tmp/isolation/sysroot/usr/share/X11
mkdir /var/tmp/isolation/sysroot/usr/share/xkeyboard-config-2
mkdir /var/tmp/isolation/sysroot/usr/share/glvnd
mkdir /var/tmp/isolation/sysroot/usr/share/drirc.d
mkdir /var/tmp/isolation/sysroot/usr/share/mime
mkdir /var/tmp/isolation/sysroot/usr/share/glycin-loaders
mkdir /var/tmp/isolation/sysroot/usr/share/pipewire
mkdir -p /var/tmp/isolation/output/apricots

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
  --ro-bind /var/tmp/isolation/sysroot/usr/share /usr/share \
  --ro-bind /usr/share/X11 /usr/share/X11 \
  --ro-bind /usr/share/xkeyboard-config-2 /usr/share/xkeyboard-config-2 \
  --ro-bind /usr/share/glvnd /usr/share/glvnd \
  --ro-bind /usr/share/drirc.d /usr/share/drirc.d \
  --ro-bind /usr/share/mime /usr/share/mime \
  --ro-bind /usr/share/glycin-loaders /usr/share/glycin-loaders \
  --ro-bind /usr/share/pipewire /usr/share/pipewire \
  --ro-bind /lib64 /lib64 \
  --ro-bind /etc /etc \
  --ro-bind /tmp/.X11-unix /tmp/.X11-unix \
  --bind /var/tmp/isolation/output/apricots "$HOME" \
  --ro-bind "$XAUTHORITY" "$HOME/.Xauthority" \
  --ro-bind "$XDG_RUNTIME_DIR/$WAYLAND_DISPLAY" "$XDG_RUNTIME_DIR/$WAYLAND_DISPLAY" \
  --ro-bind "$XDG_RUNTIME_DIR/pipewire-0" "$XDG_RUNTIME_DIR/pipewire-0" \
  --ro-bind "$XDG_RUNTIME_DIR/pulse" "$XDG_RUNTIME_DIR/pulse" \
  --ro-bind "$XDG_RUNTIME_DIR/bus" "$XDG_RUNTIME_DIR/bus" \
  --clearenv \
  --setenv HOME "$HOME" \
  --setenv USER "$USER" \
  --setenv PATH /usr/bin:/bin:/sysroot/usr/bin \
  --setenv LD_LIBRARY_PATH "/sysroot/usr/lib64" \
  --setenv XDG_RUNTIME_DIR "$XDG_RUNTIME_DIR" \
  --setenv WAYLAND_DISPLAY "$WAYLAND_DISPLAY" \
  --setenv DBUS_SESSION_BUS_ADDRESS "$DBUS_SESSION_BUS_ADDRESS" \
  --setenv PIPEWIRE_REMOTE "pipewire-0" \
  --setenv PULSE_SERVER "unix:$XDG_RUNTIME_DIR/pulse/native" \
  --setenv DISPLAY "$DISPLAY" \
  --setenv XAUTHORITY "$HOME/.Xauthority" \
  --setenv GDK_BACKEND wayland \
  --setenv LIBGL_ALWAYS_SOFTWARE "1" \
  --setenv MESA_LOADER_DRIVER_OVERRIDE "llvmpipe" \
  --setenv GSK_RENDERER "gl" \
  apricots
```

## Asc

> [!TIP]
> May need `Alt+Tab` to change to non-fullscreen mode (`1024x720`). 2D turn-based game.

```bash
mkdir /var/tmp/isolation/sysroot/usr/share/X11
mkdir /var/tmp/isolation/sysroot/usr/share/xkeyboard-config-2
mkdir /var/tmp/isolation/sysroot/usr/share/glvnd
mkdir /var/tmp/isolation/sysroot/usr/share/drirc.d
mkdir /var/tmp/isolation/sysroot/usr/share/mime
mkdir /var/tmp/isolation/sysroot/usr/share/glycin-loaders
mkdir /var/tmp/isolation/sysroot/usr/share/pipewire
mkdir -p /var/tmp/isolation/output/asc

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
  --ro-bind /var/tmp/isolation/sysroot/usr/share /usr/share \
  --ro-bind /usr/share/X11 /usr/share/X11 \
  --ro-bind /usr/share/xkeyboard-config-2 /usr/share/xkeyboard-config-2 \
  --ro-bind /usr/share/glvnd /usr/share/glvnd \
  --ro-bind /usr/share/drirc.d /usr/share/drirc.d \
  --ro-bind /usr/share/mime /usr/share/mime \
  --ro-bind /usr/share/glycin-loaders /usr/share/glycin-loaders \
  --ro-bind /usr/share/pipewire /usr/share/pipewire \
  --ro-bind /lib64 /lib64 \
  --ro-bind /etc /etc \
  --ro-bind /tmp/.X11-unix /tmp/.X11-unix \
  --bind /var/tmp/isolation/output/asc "$HOME" \
  --ro-bind "$XAUTHORITY" "$HOME/.Xauthority" \
  --ro-bind "$XDG_RUNTIME_DIR/$WAYLAND_DISPLAY" "$XDG_RUNTIME_DIR/$WAYLAND_DISPLAY" \
  --ro-bind "$XDG_RUNTIME_DIR/pipewire-0" "$XDG_RUNTIME_DIR/pipewire-0" \
  --ro-bind "$XDG_RUNTIME_DIR/pulse" "$XDG_RUNTIME_DIR/pulse" \
  --ro-bind "$XDG_RUNTIME_DIR/bus" "$XDG_RUNTIME_DIR/bus" \
  --clearenv \
  --setenv HOME "$HOME" \
  --setenv USER "$USER" \
  --setenv PATH /usr/bin:/bin:/sysroot/usr/bin \
  --setenv LD_LIBRARY_PATH "/sysroot/usr/lib64" \
  --setenv XDG_RUNTIME_DIR "$XDG_RUNTIME_DIR" \
  --setenv WAYLAND_DISPLAY "$WAYLAND_DISPLAY" \
  --setenv DBUS_SESSION_BUS_ADDRESS "$DBUS_SESSION_BUS_ADDRESS" \
  --setenv PIPEWIRE_REMOTE "pipewire-0" \
  --setenv PULSE_SERVER "unix:$XDG_RUNTIME_DIR/pulse/native" \
  --setenv DISPLAY "$DISPLAY" \
  --setenv XAUTHORITY "$HOME/.Xauthority" \
  --setenv GDK_BACKEND wayland \
  --setenv LIBGL_ALWAYS_SOFTWARE "1" \
  --setenv MESA_LOADER_DRIVER_OVERRIDE "llvmpipe" \
  --setenv GSK_RENDERER "gl" \
  asc
```
