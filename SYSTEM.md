# System Setup

Useful commands on a fresh Fedora 45 environment.

## 1. Isolate application network

Run any command inside an empty network namespace without root privileges:

```bash
unshare --net --user --map-current-user <command>
```

> [!NOTE]
> **UID Mapping:** Use `--map-root-user` when a command expects UID `0` inside the namespace, and `--map-current-user` when desktop daemons (such as PipeWire/JACK sockets in `/run/user/$UID`) require matching host user permissions.
> Prefer `--map-current-user` for a more secure operation.

### Verification

```bash
python3 urllib_inspector.py "https://www.google.com" > /dev/shm/out
# Expected: [*] Request successful! (200 OK)

unshare --net --user --map-current-user python3 urllib_inspector.py "https://www.google.com" > /dev/shm/out
# Expected: [!] Network or URL Error: [Errno 101] Network is unreachable
```

### Disabling Default Browser & URL Handlers (`null-browser`)

On a minimal Fedora desktop, prevent applications from launching Firefox or prompting to set a default URI handler by binding web schemes to a no-op desktop entry via `gio mime`:

1. Add to `~/.local/share/applications/null-browser.desktop`:
   ```ini
   [Desktop Entry]
   Type=Application
   Name=Null Browser
   Exec=/bin/true %u
   NoDisplay=true
   MimeType=x-scheme-handler/http;x-scheme-handler/https;text/html;
   ```

1. Backup your `~/.config/mimeapps.list` file.

   ```bash
   cp -i -v ~/.config/mimeapps.list mimeapps.list.bk
   ```

1. Set `null-browser.desktop` as the default handler using `gio mime` (automatically writes to `~/.config/mimeapps.list`):
   ```bash
   gio mime x-scheme-handler/http null-browser.desktop
   gio mime x-scheme-handler/https null-browser.desktop
   gio mime text/html null-browser.desktop
   ```

1. Verify the active handler and generated `~/.config/mimeapps.list`:

   - From `gnome-control-center`:
   ```bash
   env G_MESSAGES_DEBUG=all gnome-control-center applications
   ```

   Open Apps -> Default Apps and review Default web application, should be null.

   - Using `gio` CLI:
   ```bash
   gio mime x-scheme-handler/http
   # Expected: Default application for “x-scheme-handler/http”: null-browser.desktop
   ```

1. Restore entries in `~/.config/mimeapps.list` using `mimeapps.list.bk`, you may erase it later.

## 2. CPU only

### GTK 4 Workaround

Add to `/etc/environment`:

```bash
# Disable Vulkan renderer for GTK 4 to avoid software rendering overhead (tested on GNOME)
# Without it, the UI may stutter and segfault eventually
GSK_RENDERER=gl
```

### Limit heavy invocations

Use `systemd-run` with user permissions to govern system usage and avoid starvation:

```bash
systemd-run --user --scope -p CPUQuota=50% -p MemoryMax=2.0G nice -n 19 <command> [args]
# Expected: Running as unit: run-...scope; invocation ID: <ID>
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

### Resource Inspection & Memory Management

> [!TIP]
> `about:memory` -> `Measure` allows you to review total memory used and comparison of closing / opening tab memory footprint

- **`about:memory` -> `Measure`**: Deduplicated resident memory breakdown and treemap showing true cumulative RSS across all Firefox processes. Closing heavy tabs outright frees dedicated OS content processes (~200–600+ MB per tab).
- **`about:processes`**: Real-time per-process CPU and RSS monitor (Main Process, Web Content tabs, Extensions, RDD/service workers). Displays no cumulative total row and overcounts shared libraries across processes, so use it to spot active CPU loops or terminate (`X`) individual runaway content processes.

> [!NOTE]
> Unloading tabs may yield negligible RAM savings

- **`about:unloads`**: Unloads idle tab DOMs while keeping them in the tab bar (clicking the tab reloads it). Yields negligible RAM savings (~100 MB) because shared site-group processes and Main Process allocations remain active; close unused tabs instead when reclaiming memory.

> [!TIP]
> Minimize / unfocus unused tabs to save CPU ; close unused tabs if you dont need them active to save memory

## 6. Sound rendering

### Requirements

- `yoshimi-2.3.6.1-5.fc45.x86_64`
- `ardour9-9.10.0-1.fc45.x86_64`
- `lsp-plugins-lv2-1.2.37-2.fc45.x86_64`
- `pipewire-jack-audio-connection-kit-1.6.12-1.fc45.x86_64`
- `pipewire-utils-1.6.12-1.fc45.x86_64` (provides `pw-play`, `pw-top`, `pw-link`, `pw-metadata`)

### Standalone WAV Playback (`pw-play` vs `aplay`)

Prefer `pw-play` (`pipewire-utils`) over `aplay` (`alsa-utils`) for playing exported `.wav` files:

| Utility | Package | Audio Path | Behavior |
| :--- | :--- | :--- | :--- |
| `pw-play` | `pipewire-utils` | Native PipeWire client | Direct stream; mixes without locking output |
| `aplay` | `alsa-utils` | `pipewire-alsa` plugin (default) | Extra ALSA translation hop; locks only with `-D hw:...` |

```bash
# Direct native PipeWire stream
pw-play <file.wav>
```

### PipeWire Monitoring & Quantum Configuration (CPU-Only / VM)

```bash
# Monitor PipeWire nodes, DSP load, and xruns (ERR column) in a separate terminal tab
pw-top
```

```bash
# Get global PipeWire quantum to restore later
OLD_QUANTUM=$(pw-metadata -n settings 0 clock.force-quantum | grep -oP "value:'\K[^']+")
echo "OLD_QUANTUM=${OLD_QUANTUM}"

# Lock global PipeWire quantum to 2048 frames to prevent xrun audio dropouts under software rendering
pw-metadata -n settings 0 clock.force-quantum 2048

# Reset quantum back to original value when finished
pw-metadata -n settings 0 clock.force-quantum "${OLD_QUANTUM:-0}"
```

### PipeWire JACK Graph Verification & Manual Linking

Verify active ports and link Ardour's Master output directly to the hardware playback sink if auto-connect is disabled:

```bash
# List active Ardour and hardware sink ports
pw-link -l | grep -E -i "ardour|playback_F"

# Manually route Ardour Master bus to stereo output (adjust node name if needed)
pw-link "ardour:Master/audio_out 1" "alsa_output.pci-0000_00_03.0.analog-stereo.5:playback_FL"
pw-link "ardour:Master/audio_out 2" "alsa_output.pci-0000_00_03.0.analog-stereo.5:playback_FR"
```

### Yoshimi (Standalone)

```bash
# Invoke with network sandbox (-j: JACK audio, -J: JACK MIDI)
# On first run, set internal buffer size to 2048 in Yoshimi -> Settings to match PipeWire quantum, then save and restart
unshare --net --user --map-current-user pw-jack yoshimi -j -J
```

### Ardour 9 (DAW Host & Plugin Pipeline)

Invoking Ardour inside the network sandbox via PipeWire's JACK bridge:

```bash
unshare --net --user --map-current-user pw-jack ardour9
# Note: 'Gtk-Message: Failed to load module "canberra-gtk-module"' may be ignored.
# You may pass '--bypass-plugins' for initial session recovery, but omit it for normal audio/MIDI routing.
# Confirm startup logs show JACK backend initialization rather than an ALSA fallback.
```

#### Importing Audio Files (`.wav`)

- To load an existing `.wav` file onto the timeline (rather than opening a `.ardour` XML session), use **Session > Import...**.

> [!CAUTION]
> Pressing the `S` key on the keyboard splits regions rather than soloing.

- If multiple tracks overlap from `00:00:00:00`, click the **S** (Solo) button on the imported track header (or **M** to Mute other tracks) to audition it cleanly.

#### Verified Instruments & Generators

- **Yoshimi (LV2 Synthesizer):**
  - Create a **MIDI Track** (`Ctrl+Shift+N`), set **Instrument** to **Yoshimi**, and leave **Pin Mode** on **Strict-I/O**.
  - In the Mixer (`Alt+M`), enable the **In** (Input Monitoring) button so it glows orange/yellow, and route MIDI input to **Ardour > Virtual Keyboard** (`Alt+P`).
- **ACE DTMF Phone (Built-in Lua Generator):**
  - Built-in Ardour utility plugin (`ACE DTMF Phone (by Ardour Team) [Lua]`) for generating dual-tone multi-frequency audio tones directly inside Ardour without external dependencies.

#### Adding Effects (`lsp-plugins-lv2` & Built-in ACE)

In the Mixer (`Alt+M`), right-click the empty processor slot **below** the instrument on the track strip and choose **New Plugin**:

- **Reverb:** Search `reverb` and select **ACE Reverb** (built-in algorithmic reverb, zero external files) or **LSP Impulse Reverb Stereo** (requires loading an impulse response `.wav` file).
- **Dynamics & EQ:** Filter by `LSP` to insert stereo processors such as **LSP Parametric Equalizer x16 Stereo** or **LSP Compressor Stereo**.

> [!TIP]
> Use `View -> Maximize editor space` to allow easier filters ordering

#### Known Diagnostics & Troubleshooting

- **`SProv @ 0x... write failed, dropped event, time 0/0`:** Caused by Ardour's built-in Lua `SinGen` generator failing state-provider synchronization over IPC. Remove any track containing `SinGen` and use Yoshimi LV2 or ACE DTMF Phone instead.
- **No Sound Despite Moving Meters:** Check that the track's **In** monitoring button is active, the track outputs route to **Master**, and `pw-link -l` shows `ardour:Master/audio_out 1` and `2` connected to your `playback_FL`/`playback_FR` sink.
- **Licensing Note:** Ardour 9, built-in ACE Lua utilities (`ACE DTMF Phone`), `lsp-plugins-lv2`, and `yoshimi` are licensed under **GPL / LGPL like licenses**.

## 7. TTS Rendering

### Standalone

Package: `espeak-ng-1.52.0-4.fc45.x86_64`

To list all available languages and dialects (all default to `--/M` male formants):

```bash
unshare --net --user --map-current-user espeak-ng --voices=en
```

To list and apply vocal tract variants (e.g., `+f1`–`+f5`, `+Alicia`):

```bash
unshare --net --user --map-current-user espeak-ng --voices=variant
V=f1 && unshare --net --user --map-current-user espeak-ng -v en-us+$V "Systems testing - TTS." --stdout | pw-cat --playback -
V=Alicia && unshare --net --user --map-current-user espeak-ng -v en-us+$V "Testing direct ALSA routing." --stdout | aplay -f S16_LE -r 22050
```

### Connecting to OBS

- In OBS Studio, add **Application Audio Capture (PipeWire)** and select `espeak-tts`.
- Trigger speech from the CLI with a persistent node/application name:

```bash
unshare --net --user --map-current-user espeak-ng -v en-us+f3 "Build complete." --stdout | pw-cat --playback --media-name="espeak-tts" --properties='application.name="espeak-tts"' -
```

### Connecting to Ardour

#### Persistent Virtual Sink

1. Create a persistent null sink:

```bash
pw-cli create-node adapter '{ factory.name=support.null-audio-sink node.name=espeak-bus media.class=Audio/Sink object.linger=true audio.position=[FL FR] }'
```

2. Patch `espeak-bus:monitor_FL` and `espeak-bus:monitor_FR` into an Ardour Audio Track:
   - **Ardour UI:** Open **Window -> Audio Connections** (or click the track's **Input** button in the Mixer) and connect `espeak-bus` monitor ports to the track inputs.
   - **CLI:** For `pw-link` CLI example, see [PipeWire JACK Graph Verification & Manual Linking](#pipewire-jack-graph-verification--manual-linking)

3. Enable Input Monitoring (**In**) on the target Ardour track, then send speech to the bus:

```bash
unshare --net --user --map-current-user espeak-ng -v en-us+f3 "Routing through Ardour filters." --stdout | pw-cat --playback --target="espeak-bus" -
```

#### Direct CLI Linking (`pw-link`)

If an Ardour track (e.g., `TTS_In`) is already open, inspect its PipeWire port names with `pw-link -i` and target Ardour directly without a null sink:

```bash
unshare --net --user --map-current-user espeak-ng -v en-us+f3 "Direct target test." --stdout | pw-cat --playback --target="Ardour" -
```

> [!TIP]
> Using the persistent virtual sink above is cleaner for live streaming because Ardour keeps its input ports stably connected to the sink's monitor ports regardless of how quickly `espeak-ng` starts and stops.
