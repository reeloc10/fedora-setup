# Twitch Streaming Setup

## Twitch Website Integration

### Official Documentation & Ingest Servers

- [Official Ingest Recommendation Page](https://help.twitch.tv/s/twitch-ingest-recommendation)

### Stream Info Profiles

> [!NOTE]
> AFAIK, the Twitch website supports up to 5 stream manager layouts (upper left corner on the Stream Manager page).
> However, the layout configuration excludes stream information.

#### Neovim IDE integration
- Title: Neovim-based IDE live (vibe) coding over Fedora 45
- Going live message: reeloc10 SW tinkering
- Category: Software and Game Development
- Tags: English Linux Fedora Fedora45 nvim

#### Halls of Torment
- Title: Halls of Torment (Prelude) + Fedora 45
- Going live message: reeloc10 gaming over Fedora 45 (Halls of Torment - Prelude)
- Category: Halls of Torment
- Tags: English Linux Fedora Fedora45 games DropsEnabled

#### TTS
- Title: Casual Fedora 45 out-of-the-box TTS demo
- Going live message: reeloc10 TTS tinkering
- Category: Science & Technology
- Tags: English Linux Fedora Fedora45 audio tts

#### Ardour 9 sound rendering
- Title: Casual Fedora 45 audio session (Ardour-9)
- Going live message: reeloc10 tinkering
- Category: Music
- Tags: English Linux Fedora Fedora45 audio Ardour

#### Blender 2D + 3D rendering
- Title: Fedora 45 2D + 3D session
- Going live message: reeloc10 tinkering
- Category: Art
- Tags: English Linux Fedora Fedora45 blender blender3d

## Video Constraints

- **Supported resolution:** `720p` only (`1280x720`)

## OBS Setup and Workarounds

### Bubblewrapped OBS

> [!NOTE]
> For network connection (while streaming), add `--share-net` after `--unshare-all`
> Copy your original config for a configured start point

```bash
mkdir -p /var/tmp/obs-sandbox/output/.config
cp -rv ~/.config/obs-studio /var/tmp/obs-sandbox/output/.config/obs-studio
```

- Isolated command:

> [!TIP]
> On a CPU-only system, pin OBS to different CPUs than the game (Steam/...) to reduce contention. On my setup: Steam `0-3`, OBS `4-5` (6 total).

```bash
taskset -c 4-5 bwrap \
  --unshare-all --share-net \
  --new-session \
  --die-with-parent \
  --dev /dev \
  --proc /proc \
  --tmpfs /tmp \
  --tmpfs /run \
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
  --setenv PATH /usr/bin:/bin \
  --setenv XDG_RUNTIME_DIR "$XDG_RUNTIME_DIR" \
  --setenv WAYLAND_DISPLAY "$WAYLAND_DISPLAY" \
  --setenv DBUS_SESSION_BUS_ADDRESS "$DBUS_SESSION_BUS_ADDRESS" \
  --setenv PIPEWIRE_REMOTE "pipewire-0" \
  --setenv PULSE_SERVER "unix:$XDG_RUNTIME_DIR/pulse/native" \
  --setenv DISPLAY "$DISPLAY" \
  --setenv XAUTHORITY "$HOME/.Xauthority" \
  --setenv GDK_BACKEND wayland \
  --setenv QT_QPA_PLATFORM wayland \
  obs
```

### OBS output configuration

- Output mode: Advanced
- Audio encoder: libfdk AAC
- Rescale output: Area
- 1280x720
- Rate control: CBR, 3000 Kbps
- Keyframe interval: 2s
- CPU usage: ultrafast
- Profile: high
- x264 options: `threads=1`, disabling x264 multithreading to restrict OBS vCPU usage

### Sharper transform

For 1280x720 source window size:

- Choose Transform -> reset transform
- Keep Automatic borders
- Crop: {25, 25, 61, 26}

Verify with a short recording.

### Troubleshooting DNS issues

Verify non-empty output:

```bash
bwrap \
...
getent ahosts ingest.global-contribute.live-video.net
```
### Recovering from OBS echo

While OBS is closed:

```bash
systemctl --user restart wireplumber pipewire pipewire-pulse
```

### OBS CPU usage

- Minimize OBS window to save CPU/GPU (~30% CPU)
- Restore or open GNOME Overview (`Super` or custom shortcut like `F2`) to glance at windows

### Audio Isolation & Multi-Track Routing (PipeWire + OBS)

#### 1. Isolate Desktop Audio (Per-Application Capture)

Disable global Desktop Audio capture so browser tutorials, system notifications, or `pw-play` checks stay private in your headphones:

1. Open **File > Settings > Audio**, set **Desktop Audio** and **Desktop Audio 2** to **Disabled**, and click **Apply**.
2. In the **Sources** dock, click **+** and add **Application Audio Capture (PipeWire)** for each application viewers should hear (e.g., `Ardour` / `ardour9`).
3. In the source properties, set **Match Priority** to **Match title, otherwise find window of same class/executable** so OBS reconnects automatically across sessions.

#### 2. Multi-Track Matrix (`Edit > Advanced Audio Properties`)

Configure up to 6 independent stereo audio tracks to separate live stream audio and the saved Twitch VOD track (leave **Audio Monitoring** set to **Monitor Off** for captured apps to prevent echo):

| Track | Purpose | Checked Sources |
| :--- | :--- | :--- |
| **Track 1** | Live Stream Mix | `Mic/Aux` + `Ardour Audio` (and any live-safe sources) |
| **Track 2** | Twitch VOD Track | `Mic/Aux` + `Ardour Audio` (exclude audio stripped from VODs) |

#### 3. Output & VOD Binding (`File > Settings > Output`)

Set **Output Mode** to **Advanced**:

- **Streaming tab:** Set **Audio Track** to **1**. Enable **Twitch VOD Track** and set it to **2**.

### Connecting Ardour output to OBS input

Ardour has advanced capabilities one may want to use for OBS capture.

In addition one may wish selective application capture rather than capturing all desktop audio.

1. Disable default desktop capturing
- Open File > Settings > Audio.
- Under Global Audio Devices, set Desktop Audio and Desktop Audio 2 to Disabled, then click Apply and OK.
- Verification: The Desktop Audio meter bar disappears from the OBS Audio Mixer dock.

2. Disable default Microphone capturing
- Open File > Settings > Audio.
- Under Global Audio Devices, set Mic/Auxiliary Audio (and Mic/Auxiliary Audio 2–4 if any are enabled) to Disabled, then click Apply and OK.
- Verification: The mic channel disappears from the OBS Audio Mixer dock.

3. Using pw-link
- Package `pipewire-utils-1.6.12-1.fc45.x86_64`
    1. Save PipeWire links before changes (in `/dev/shm` so the working tree stays clean)
    ```bash
    pw-link -iol > /dev/shm/pw_link_before
    ```
    2. Create an intermediate PipeWire null sink (exposed to PulseAudio clients)
    ```bash
    pw-cli create-node adapter '{ factory.name=support.null-audio-sink node.name=obs_isolated node.description="OBS_Isolated" media.class=Audio/Sink object.linger=true }'
    ```
    3. In OBS, add **Audio Output Capture (PulseAudio)** and choose **OBS_Isolated**
    4. Connect Ardour output to `obs_isolated` input ports
    ```bash
    # Review output ports
    pw-link -o
    # Detect Ardour master output, 2 channels (stereo)
    # Review input ports
    pw-link -i
    # Detect obs_isolated input ports (obs_isolated:playback_FL / playback_FR)
    # Connect Ardour output to obs_isolated input ports
    pw-link "ardour:Master/audio_out 1" obs_isolated:playback_FL
    pw-link "ardour:Master/audio_out 2" obs_isolated:playback_FR
    # Review changes
    pw-link -iol > /dev/shm/pw_link_after
    diff /dev/shm/pw_link_before /dev/shm/pw_link_after
    ```
    5. Verify Ardour master output increases the OBS **Audio Output Capture (PulseAudio)** meter (or verify mic input if routing a mic through Ardour)
    6. Disconnect direct speaker output from Ardour master (avoids echo when monitoring via OBS and `Ambiguous latency` warnings)
    ```bash
    pw-link -d "ardour:Master/audio_out 1" alsa_output.pci-0000_00_03.0.analog-stereo:playback_FL
    pw-link -d "ardour:Master/audio_out 2" alsa_output.pci-0000_00_03.0.analog-stereo:playback_FR
    ```
    7. Reconnect direct speaker output to Ardour master once finished and Ardour is back in standalone mode:
    ```bash
    pw-link "ardour:Master/audio_out 1" alsa_output.pci-0000_00_03.0.analog-stereo:playback_FL
    pw-link "ardour:Master/audio_out 2" alsa_output.pci-0000_00_03.0.analog-stereo:playback_FR
    ```
4. Testing
- Record a short capture with no video, and verify that only the routed Ardour audio (not general desktop sound) is heard.

### OBS Mute Hotkey
1. Open **File > Settings > Hotkeys** in OBS Studio.
2. Under **Audio Output Capture (PulseAudio)**, choose **Mute** and assign a key (e.g., `Ctrl+M`).
3. Choose **Unmute** and assign the same key (e.g., `Ctrl+M`) to toggle mute on and off.
4. Click **Apply** and **OK**.
5. Verification: Pressing the assigned key toggles mute on and off without any transient spike.
- Meter becomes greyed out and voice is muted during recordings.
