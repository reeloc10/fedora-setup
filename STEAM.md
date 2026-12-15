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
> I could not find the grphics configuration in the main window ; only after entering a room scenario.
