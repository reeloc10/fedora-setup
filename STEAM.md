# Games On Steam

- **TODO** For how to install and run - move from ESPORTS.md

## World War Legion

- 2.4 GB download from Steam
- Free, non free premium additions
- To run in non-full screen mode: `-screen-fullscreen 0 -screen-width 800 -screen-height 600 -screen-quality Low`. Game lowest resolution is `800x600`.
- No volume control settings: to adjust volume:
```bash
wpctl status
# look for `FMOD Ex App` and retrieve id number.
wpctl set-volume 68 0.5
```
To set Graphics and Sound in game:

1. Enter a room, can be private
2. Press <esc>
3. Choose Graphics or Sound

- Even in lowest settings, FPS still lagging significantly on my CPU only PC; Still, RAM usage is OK and configuration is not laggy.

> [!WARNING]
> Graphics configuration could not be found in main window ; found in a room scenario , after pressing `<esc>`.

## Play Frontline 1942: Battles of the World War 2

- Waived: additional EULA.

## Play Aces High III

- Waived: additional EULA.

## Army Troop Remastered - Demo

- only 650 MB

### Failed CPU Load Test:

- **Result:** Failed / rejected due to CPU and software-rendering load.
- **Setup:** Fedora 45 (6 vCPUs, 4 vCPUs pinned, 12 GiB RAM), `llvmpipe` software rendering, and `x264` encoding.
- **Log Check:** `content_log.txt` showed normal download/uninstall scheduler events (`result No Error`) and contained no rendering or CPU-starvation diagnostics.
- **Failure Mode:** Real-time 3D frame rasterization on `llvmpipe` combined with `x264` encoding exceeded available pinned-vCPU headroom (or hit unstable frame pacing / broken UI rendering), making it unsuitable alongside stream encoding.
- **Takeaway:** Skipped/uninstalled rather than forcing sustained CPU load on the VM.

## Rejected: America's Army: Proving Grounds (`AppID 203290`)

- **Status:** Skipped (not downloaded).
- **Footprint & Platform:** ~10–18 GB Windows-only Unreal Engine 3 tactical shooter (requires Proton; no native Linux client).
- **VM & Server Constraints:** Real-time 3D rendering is too heavy for `llvmpipe` + `x264` across 4 pinned vCPUs, official servers shut down in May 2022.

- Setting is modern tactical rather than WWII.

## Rejected: Delta Force (`AppID 2507950`)

- **Status:** Skipped (not installed).
- **Platform & Anti-Cheat:** Windows-only 3D tactical/extraction shooter; Anti-Cheat Expert (ACE) blocks standard Linux/Proton desktop execution.
- **VM & Drops Constraints:** Modern 3D engine is unviable on `llvmpipe` + `x264` across 4 pinned vCPUs, drops require a Level Infinite Pass account, and active December 2026 drops require paid subs.

## Rejected: Modern Tanks: War Tank Games (`AppID 782660`)

- **Status:** Skipped (not installed).
- **Platform & Driver Warning:** ~3 GB F2P 3D tank shooter by XDEVS LTD; Steam Linux specs warn `"MESA may not work reliably"` and require binary AMD/NVIDIA drivers (`8 GB` RAM).
- **VM & Setup Constraints:** Real-time 3D rendering under `llvmpipe` + `x264` across 4 pinned vCPUs is unviable, uses a third-party EULA.

- Has a modern setting rather than WWII.

## Rejected: Battle Tanks: World War II (`AppID 782670`)

- **Status:** Skipped (not installed).
- **Platform & Driver Warning:** ~3 GB Unity URP 3D F2P multiplayer tank shooter; Steam Linux requirements explicitly warn `"MESA may not work reliably"` and require binary AMD/NVIDIA drivers.
- **VM & Setup Constraints:** Real-time 3D URP rendering under `llvmpipe` + `x264` across 4 pinned vCPUs is unviable, and it uses third-party EULA/multiplayer backends (Nakama/Photon).

## Rejected: Striker Zone: Gun Games Online (`AppID 2430370`)

- **Status:** Skipped (not installed).
- **Platform & Driver Warning:** Unity 3D F2P mobile-port PvP shooter by XDEVS LTD; Steam Linux specs explicitly warn `"MESA may not work reliably"` and call for binary AMD/NVIDIA drivers.
- **VM & Setup Constraints:** Real-time 3D rendering on `llvmpipe` + `x264` across 4 pinned vCPUs is unviable, uses Nakama/Photon backends and custom EULA.

- Has a modern setting rather than WWII.

## Pending HW: War Thunder (TM) (`AppID 236390`)

- **Status:** Skipped (not installed) - pending dGPU.
- **Footprint & Hardware:** ~22–95 GB native Linux Vulkan 3D vehicle combat title requiring dedicated GPU drivers; unviable under `llvmpipe` + `x264` across 4 pinned vCPUs.
- **Anti-Cheat, VM Policy & Accounts:** Uses an external launcher and BattlEye Anti-Cheat, which restricts VM sessions and carries EULA/account enforcement risks; drops may require third-party account linking.
- **Non-Matchmaking Modes:** Allows Test Drive / Test Flight, Single Missions, User Missions, and Custom Battles without enforcing anti-cheat. Even without the full experience, it can still be demonstrated.

## Tested / Rejected: Combat Master: Season 5 (`AppID 2281730`)

- **Status:** Tested / Rejected due to CPU/software-rendering lag alongside `x264`.
- **Platform & Specs:** Free-to-play native Linux Unity (`IL2CPP`/`Burst`) FPS (`4 GB` RAM, `OpenGL 2.1`, `2 GB` disk); no kernel anti-cheat or third-party launcher.
- **Test Focus & Caveats:** Modern tactical setting (not WWII); verify native Linux binary vs. Proton launch, upfront video/audio menus, and CPU headroom under `llvmpipe` + `x264` across 4 pinned vCPUs.
- Free, non-free premium additions.
- To run in windowed mode: `-screen-fullscreen 0 -screen-width 640 -screen-height 480`. Lowest in-game resolution is `640x480`.

To set Graphics and Sound in game:

1. Enter a room, can be private
2. Press `Esc`
3. Choose Graphics or Sound

- Even on the lowest settings, FPS still lags significantly on my CPU-only setup; RAM usage is fine and settings menus are responsive.
- Shares the same developer (Alfa Bravo Inc.) and Unity (`IL2CPP`/`Burst`) engine stack as `World War Legion`.

## Rejected: Enlisted (`AppID 2051620`)

- **Status:** Skipped (not installed).
- **Footprint & Hardware:** ~55 GiB download / ~60 GiB on disk (Steam lists 49 GB storage) WWII 3D squad shooter requiring dedicated GPU specs; unviable under `llvmpipe` + `x264` across 4 pinned vCPUs.
- **Platform & Anti-Cheat:** Heavy 3D rendering with BattlEye/launcher/account constraints makes it incompatible with a lightweight VM setup.

## Pending HW: Ember and Blade Demo (`AppID 3758770`)

- **Status:** Blocked / failed to reach gameplay under `llvmpipe` (even with unbounded wait) - pending dGPU.
- **Footprint & Engine:** ~3.74 GiB download / ~6.62 GiB disk; native Linux 64-bit Unity.
- **Rendering Findings:**
  - **Vulkan-only:** OpenGL Core is not compiled into the build (`-force-glcore` fails with `Forced GfxDevice 'OpenGL Core' was not built from editor`).
  - **Default launch:** Automatically rejects `llvmpipe` (`deviceType=4`, `Vulkan detection: 0`) and exits with `No supported renderers found`.
  - **Forced device (`-force-vulkan -force-device-index 0`):** Initializes Steamworks, loads data, and reaches `StartScreenPresenter`, but stalls indefinitely during live shader/FX pre-warming until failing to load.

> [!NOTE]
> **Sandbox:** User may activate `null-browser.desktop` to safely catch any external URL/OAuth prompts.

## Waived: Cloudbreaker Demo (`AppID 4248200`)

- **Status:** Waived.
- **Footprint & Engine:** ~200 MB class observed (~500 MB Steam listing); Godot-based 2D survivors-like / inventory-management bullet-heaven (Ballast Games) with native Linux / SteamOS support.
- **Reason:** 2D presentation and slower pacing do not fit the current stream/evaluation target.
