#!/usr/bin/env bash
set -euo pipefail

CONFIG_JSON="$HOME/.config/quickshell/my-shell/config.json"
HYPRLOCK_BASE="$HOME/.config/hypr/hyprlock.conf"
TMP_FRAME="/tmp/my-shell-lockframe.png"
TMP_CONF="/tmp/my-shell-hyprlock.conf"

if ! command -v hyprlock >/dev/null 2>&1 || [ ! -f "$HYPRLOCK_BASE" ]; then
    exec ryoku-shell lock
fi

WALL=""
if [ -f "$CONFIG_JSON" ] && command -v python3 >/dev/null 2>&1; then
    WALL=$(python3 - << 'PY'
import json, os
p = os.path.expanduser("~/.config/quickshell/my-shell/config.json")
with open(p) as f:
    d = json.load(f)
follow = d.get("lockscreenFollowDesktop", True)
ls = (d.get("lockscreenWallpaperPath") or "").strip()
wp = (d.get("wallpaperPath") or "").strip()
print(wp if (follow or not ls) else ls)
PY
)
fi

BG_PATH="$WALL"
if [ -n "$WALL" ] && [ -f "$WALL" ]; then
    EXT="${WALL##*.}"
    EXT="${EXT,,}"
    case "$EXT" in
        mp4|webm|mkv|gif)
            if command -v ffmpeg >/dev/null 2>&1; then
                ffmpeg -y -i "$WALL" -frames:v 1 -q:v 2 "$TMP_FRAME" >/dev/null 2>&1 && BG_PATH="$TMP_FRAME"
            fi
            ;;
    esac
fi

if [ -n "$BG_PATH" ] && [ -f "$BG_PATH" ]; then
    sed "s|^\s*path\s*=.*|    path = $BG_PATH|" "$HYPRLOCK_BASE" > "$TMP_CONF"
    exec hyprlock -c "$TMP_CONF"
else
    exec hyprlock -c "$HYPRLOCK_BASE"
fi
