#!/usr/bin/env bash
set -euo pipefail

B0="${1:-0}"
B1="${2:-0}"
B2="${3:-0}"
B3="${4:-0}"
B4="${5:-0}"
B5="${6:-0}"
B6="${7:-0}"

CONF="/tmp/my-shell-eq.conf"
PIDFILE="/tmp/my-shell-eq.pid"
SINK_NAME="my-shell-eq"

# Stop previous EQ filter-chain process cleanly
if [ -f "$PIDFILE" ]; then
    OLD_PID="$(cat "$PIDFILE" 2>/dev/null || true)"
    rm -f "$PIDFILE"
    if [ -n "$OLD_PID" ] && kill -0 "$OLD_PID" 2>/dev/null; then
        kill "$OLD_PID" 2>/dev/null || true
        sleep 0.1
    fi
fi

# If all bands are 0 (Flat), leave hardware sink directly active
if [ "$B0" = "0" ] && [ "$B1" = "0" ] && [ "$B2" = "0" ] && [ "$B3" = "0" ] && [ "$B4" = "0" ] && [ "$B5" = "0" ] && [ "$B6" = "0" ]; then
    exit 0
fi

cat << CONFEOF > "$CONF"
context.properties = {
    log.level = 0
}
context.spa-libs = {
    audio.convert.* = audioconvert/libspa-audioconvert
    support.*       = support/libspa-support
}
context.modules = [
    { name = libpipewire-module-protocol-native }
    { name = libpipewire-module-client-node }
    { name = libpipewire-module-adapter }
    {
        name = libpipewire-module-filter-chain
        args = {
            node.description = "my-shell Equalizer"
            media.name       = "my-shell Equalizer"
            filter.graph = {
                nodes = [
                    { type = builtin name = eq_b0 label = bq_lowshelf  control = { "Freq" = 60.0    "Q" = 0.707 "Gain" = ${B0}.0 } }
                    { type = builtin name = eq_b1 label = bq_peaking   control = { "Freq" = 170.0   "Q" = 1.0   "Gain" = ${B1}.0 } }
                    { type = builtin name = eq_b2 label = bq_peaking   control = { "Freq" = 350.0   "Q" = 1.0   "Gain" = ${B2}.0 } }
                    { type = builtin name = eq_b3 label = bq_peaking   control = { "Freq" = 1000.0  "Q" = 1.0   "Gain" = ${B3}.0 } }
                    { type = builtin name = eq_b4 label = bq_peaking   control = { "Freq" = 3000.0  "Q" = 1.0   "Gain" = ${B4}.0 } }
                    { type = builtin name = eq_b5 label = bq_peaking   control = { "Freq" = 6000.0  "Q" = 1.0   "Gain" = ${B5}.0 } }
                    { type = builtin name = eq_b6 label = bq_highshelf control = { "Freq" = 16000.0 "Q" = 0.707 "Gain" = ${B6}.0 } }
                ]
                links = [
                    { output = "eq_b0:Out" input = "eq_b1:In" }
                    { output = "eq_b1:Out" input = "eq_b2:In" }
                    { output = "eq_b2:Out" input = "eq_b3:In" }
                    { output = "eq_b3:Out" input = "eq_b4:In" }
                    { output = "eq_b4:Out" input = "eq_b5:In" }
                    { output = "eq_b5:Out" input = "eq_b6:In" }
                ]
            }
            audio.channels = 2
            audio.position = [ FL FR ]
            capture.props = {
                node.name   = "${SINK_NAME}"
                media.class = Audio/Sink
            }
            playback.props = {
                node.name    = "${SINK_NAME}-out"
                node.passive = true
            }
        }
    }
]
CONFEOF

pipewire -c "$CONF" >/dev/null 2>&1 &
EQ_PID=$!
echo "$EQ_PID" > "$PIDFILE"

# Wait briefly for the sink to appear in PipeWire, then make it default and move active streams
for _ in $(seq 1 15); do
    if pactl list short sinks 2>/dev/null | grep -q "$SINK_NAME"; then
        pactl set-default-sink "$SINK_NAME" >/dev/null 2>&1 || true
        for id in $(pactl list short sink-inputs 2>/dev/null | awk '{print $1}'); do
            pactl move-sink-input "$id" "$SINK_NAME" >/dev/null 2>&1 || true
        done
        break
    fi
    sleep 0.1
done
