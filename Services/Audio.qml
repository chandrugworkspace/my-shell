pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

Singleton {
    id: root

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource

    readonly property int volumePercent: {
        if (!root.sink || !root.sink.audio)
            return 0;
        return Math.round(root.sink.audio.volume * 100);
    }
    readonly property bool muted: !!(root.sink && root.sink.audio && root.sink.audio.muted)
    readonly property string sinkName: {
        if (!root.sink)
            return "No Output";
        return root.sink.nickname || root.sink.description || root.sink.name || "Output";
    }

    readonly property var outputSinks: {
        const result = [];
        const nodes = Pipewire.nodes ? Pipewire.nodes.values : [];
        for (let i = 0; i < nodes.length; i++) {
            const n = nodes[i];
            if (n && n.isSink && !n.isStream)
                result.push(n);
        }
        return result;
    }

    signal volumeChangedByUser(int percent, bool muted)

    PwObjectTracker {
        objects: root.sink ? [root.sink] : []
    }

    PwObjectTracker {
        objects: root.outputSinks
    }

    function icon() {
        if (root.muted || root.volumePercent <= 0)
            return "󰖁";
        if (root.volumePercent < 35)
            return "󰕿";
        if (root.volumePercent < 70)
            return "󰖀";
        return "󰕾";
    }

    function setVolume(percent) {
        if (!root.sink || !root.sink.audio)
            return;
        const clamped = Math.max(0, Math.min(100, Math.round(percent)));
        root.sink.audio.volume = clamped / 100.0;
        if (clamped > 0 && root.sink.audio.muted)
            root.sink.audio.muted = false;
        root.volumeChangedByUser(clamped, root.sink.audio.muted);
    }

    function adjustVolume(delta) {
        root.setVolume(root.volumePercent + delta);
    }

    function toggleMute() {
        if (!root.sink || !root.sink.audio)
            return;
        root.sink.audio.muted = !root.sink.audio.muted;
        root.volumeChangedByUser(root.volumePercent, root.sink.audio.muted);
    }

    function selectSink(node) {
        if (!node)
            return;
        Pipewire.preferredDefaultAudioSink = node;
    }

    function cycleSink() {
        const sinks = root.outputSinks;
        if (sinks.length < 2)
            return;
        let idx = 0;
        for (let i = 0; i < sinks.length; i++) {
            if (root.sink && sinks[i].id === root.sink.id) {
                idx = i;
                break;
            }
        }
        root.selectSink(sinks[(idx + 1) % sinks.length]);
    }
}
