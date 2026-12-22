#!/usr/bin/env bash
set -u

STATE="${XDG_RUNTIME_DIR:-/tmp}/ryoku-reload-cover.json"
if [ -f "$STATE" ]; then
    TOKEN="$(jq -r '.token // empty' "$STATE" 2>/dev/null || true)"
    PID="$(jq -r '.pid // empty' "$STATE" 2>/dev/null || true)"
    if [ -n "$TOKEN" ] && command -v ryoku-reload-cover >/dev/null 2>&1; then
        ryoku-reload-cover finish "$TOKEN" >/dev/null 2>&1 || true
    fi
    if [ -n "$PID" ] && [[ "$PID" =~ ^[0-9]+$ ]] && kill -0 "$PID" 2>/dev/null; then
        kill "$PID" 2>/dev/null || true
    fi
    rm -f "$STATE"
fi
pkill -f "/[r]eload-cover" 2>/dev/null || true
