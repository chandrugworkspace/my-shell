#!/usr/bin/env bash
set -euo pipefail

MODE="${1:-region}"
OUT="/tmp/my-shell-shot-preview.png"
rm -f "$OUT"

if [ "$MODE" = "full" ]; then
    grim "$OUT"
else
    GEOM="$(slurp)" || exit 0
    [ -z "$GEOM" ] && exit 0
    grim -g "$GEOM" "$OUT"
fi

if [ -s "$OUT" ]; then
    if command -v qs >/dev/null 2>&1; then
        qs ipc -c my-shell call screenshot preview "$OUT" >/dev/null 2>&1 || true
    fi
fi
