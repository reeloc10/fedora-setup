# System Setup

Useful commands on a fresh Fedora 45 environment.

## 1. Isolate application network

Run any command inside an empty network namespace without root privileges:

```bash
unshare --net --user --map-root-user <command>
```

### Verification

```bash
python3 urllib_inspector.py "https://www.google.com" > /dev/shm/out
# Expected: [*] Request successful! (200 OK)

unshare --net --user --map-root-user python3 urllib_inspector.py "https://www.google.com" > /dev/shm/out
# Expected: [!] Network or URL Error: [Errno 101] Network is unreachable
```

## 2. CPU only

Add to `/etc/environment`:

```bash
# Disable Vulkan renderer for GTK 4 to avoid software rendering overhead (tested on GNOME)
# Without it, the UI may stutter and segfault eventually
GSK_RENDERER=gl
```

## 3. Counting LOC

```bash
git clone --depth 1 <clone url>
find <cloned folder> -type f -name '*.lua' -print0 | xargs -0 wc -l
```

## 4. Desktop Notification with Sound

```bash
# Requires libnotify, may require sound-theme-freedesktop and libcanberra-gtk3
notify-send -h string:sound-name:bell "Front Desk Bell" "New chat message"
```

## 5. Firefox

### Workaround: File Picker Fails Without Nautilus (`xdg-desktop-portal-gnome`)

In `about:config`, set:
- `widget.use-xdg-desktop-portal.file-picker` = `0` (uses Firefox's native GTK file dialog instead of delegating to `org.gnome.Nautilus`)

## 6. Sound

### Requirements

- yoshimi-2.3.6.1-5.fc45.x86_64
- ardour9-9.10.0-1.fc45.x86_64
- lsp-plugins-lv2-1.2.37-2.fc45.x86_64
- pipewire-jack-audio-connection-kit-1.6.12-1.fc45.x86_64

### Setting yoshimi

Initial configuration:

```bash
# Configuring Pulsewire for slower CPU
pw-metadata -n settings 0 clock.force-quantum 2048
# Set internal buffer size to 2048 in Yoshimi -> settings and restart
unshare --net --user pw-jack yoshimi -j -J
```

Invoking yoshimi

```bash
# Monitoring pulsewire on another tab
pw-top
# Invoke with network sandbox
unshare --net --user pw-jack yoshimi -j -J
```
