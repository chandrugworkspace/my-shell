#!/usr/bin/env bash
set -euo pipefail

MODE="${1:-region}"
OUT="/tmp/my-shell-rec-preview.mp4"
THUMB="/tmp/my-shell-rec-thumb.png"
PIDFILE="/tmp/my-shell-rec.pid"

if [ "$MODE" = "stop" ]; then
    if [ -f "$PIDFILE" ]; then
        PID="$(cat "$PIDFILE" 2>/dev/null || true)"
        rm -f "$PIDFILE"
        if [ -n "$PID" ] && kill -0 "$PID" 2>/dev/null; then
            kill -INT "$PID" 2>/dev/null || true
            for _ in $(seq 1 20); do
                kill -0 "$PID" 2>/dev/null || break
                sleep 0.1
            done
        fi
    fi
    qs ipc -c my-shell call screenshot recordStop >/dev/null 2>&1 || true
    if [ -s "$OUT" ]; then
        ffmpeg -y -i "$OUT" -frames:v 1 -q:v 2 "$THUMB" >/dev/null 2>&1 || true
        qs ipc -c my-shell call screenshot recordPreview "$OUT" "$THUMB" >/dev/null 2>&1 || true
    fi
    exit 0
fi

if ! command -v wf-recorder >/dev/null 2>&1; then
    command -v notify-send >/dev/null 2>&1 && notify-send "my-shell Screen Record" "Install wf-recorder first: sudo pacman -S wf-recorder"
    exit 1
fi

rm -f "$OUT" "$THUMB"
if [ "$MODE" = "region" ]; then
    GEOM="$(slurp)" || exit 0
    [ -z "$GEOM" ] && exit 0
    wf-recorder -g "$GEOM" -f "$OUT" >/dev/null 2>&1 &
else
    wf-recorder -f "$OUT" >/dev/null 2>&1 &
fi

REC_PID=$!
echo "$REC_PID" > "$PIDFILE"
qs ipc -c my-shell call screenshot recordStart >/dev/null 2>&1 || true
