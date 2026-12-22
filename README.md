# my-shell

Custom modular **Quickshell (`Qt6/QML`)** desktop shell for **Hyprland on CachyOS Linux** (tuned for ASUS Vivobook 16: Intel Core i5, 16 GB RAM, RTX 4050).

## Features
- **Dynamic Wallpaper Theming** (`Services/Wallpaper.qml`, `Theme.qml`) — Automatic Material 3 color extraction via `matugen 4.2.0` (`wallust` fallback), with instant native `WlrLayer.Background` rendering for static images and `mpvpaper` support for video wallpapers (`.mp4`, `.webm`, `.mkv`, `.gif`).
- **Floating Island Top Bar** (`Bar/`) — 5 switchable bar styles (`island`, `orpheus`, `dock`, `notch`, `sidebar`), wallpaper-tinted active workspaces, compact audio equalizer, centered MPRIS media pill with pop-out `MediaPopup`, active app icons (deduplicated & helper-window filtered), Bluetooth / Audio / Network popups, 12-hour animated clock + calendar dropdown, and horizontal battery icon with charging indicator & health on hover.
- **Multi-Style App Launcher** (`Launcher/Launcher.qml`) — `hero` (with custom banner photo), `main`, `okshell`, and `kairos` styles with fuzzy matching and `Terminal=true` app support (`kitty`).
- **Physical Clipboard** (`Overlays/ClipboardPopup.qml`) — Bottom-center clipboard history (`cliphist`) with **All** & persistent **Starred** tabs (`starred.json`), search, inline image previews, and delete/clear actions.
- **Quick Settings Panel** (`Overlays/QuickSettings.qml`) — 5-section telemetry, toggles (Wi-Fi, Bluetooth, Night Light, Keep Awake, DND, Mic, Game Mode), power profiles, sliders, and session actions.
- **Hyperion-Style Settings Hub** (`Settings/SettingsWindow.qml`) — Searchable, collapsible numbered hub with live `Canvas` telemetry graphs, Undo history, wallpaper/video picker, widget toggles, keyboard backlight (`asus::kbd_backlight`), and `nwg-displays` integration.
- **Capture & Preview Studio** (`Overlays/ScreenshotOverlay.qml`, `scripts/screenshot.sh`, `scripts/record.sh`) — Corner-bracket + scanline shutter animation, preview-before-save, movable & resizable rule-of-thirds crop, freehand doodle annotations, `wl-copy --type image/png`, and screen recording preview.
- **Real PipeWire 7-Band EQ** (`Overlays/EqualizerPopup.qml`, `scripts/apply-eq.sh`) — Built-in `libpipewire-module-filter-chain` parametric equalizer (`60Hz`–`16kHz`) with presets and persistent custom bands.
- **Battery-Aware Optimization** — Automatically disables the home-screen wave visualizer and keyboard backlight (`asus::kbd_backlight`) on battery, caps visualizer framerate at `30 fps`, and uses `Canvas.Image` for low CPU/GPU/RAM usage.

## Keybinds (`~/.config/hypr/user.lua`)
| Shortcut | Action |
| --- | --- |
| `SUPER + Space` | Toggle App Launcher |
| `SUPER + V` | Toggle Clipboard |
| `SUPER + ,` | Toggle Settings Hub |
| `SUPER + M` | Toggle Wave Audio Visualizer |
| `SUPER + Escape` | Toggle Quick Settings |
| `SUPER + SHIFT + S` | Region Screenshot (Capture Studio) |
| `Print` | Full Screenshot (Capture Studio) |
| `SUPER + L` | Lock Screen (`ryoku-qylock-lock`) |

## Usage
```bash
git clone https://github.com/chandrugworkspace/my-shell.git ~/.config/quickshell/my-shell
qs -n -d -c my-shell
```

## Dependencies
`quickshell`, `matugen`, `ffmpeg`, `mpvpaper`, `cava`, `grim`, `slurp`, `wl-clipboard`, `cliphist`, `brightnessctl`, `networkmanager`, `bluez-utils`, `pipewire`, `nwg-displays`, `kitty`, and `JetBrainsMono Nerd Font` (`wf-recorder` optional for screen recording).
