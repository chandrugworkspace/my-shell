import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import ".."
import "../Services"

PanelWindow {
    id: win

    required property ShellScreen modelData
    screen: modelData
    visible: Config.visualizerEnabled && !SystemState.onBattery

    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "my-shell-visualizer"
    exclusionMode: ExclusionMode.Ignore

    anchors {
        left: true
        right: true
        bottom: true
    }
    margins {
        bottom: 18
        left: Math.max(0, Config.visualizerX)
        right: Math.max(0, Config.visualizerX)
    }

    implicitHeight: Math.max(96, Config.visualizerHeight)
    color: "transparent"

    readonly property int barCount: Math.max(16, Config.visualizerBars)
    property var targetLevels: []
    property var smoothLevels: []
    property real phase: 0
    property real audioEnergy: 0
    property string cavaConfigPath: "/tmp/my-shell-cava.conf"

    function ensureArrays() {
        if (win.targetLevels.length !== win.barCount) {
            const t = [];
            const s = [];
            for (let i = 0; i < win.barCount; i++) {
                t.push(0);
                s.push(0);
            }
            win.targetLevels = t;
            win.smoothLevels = s;
        }
    }

    Component.onCompleted: {
        win.ensureArrays();
        if (win.visible)
            writeConfigProc.running = true;
    }

    onVisibleChanged: {
        if (win.visible) {
            writeConfigProc.running = true;
        } else {
            cavaProc.running = false;
        }
    }

    Process {
        id: writeConfigProc
        command: [
            "sh", "-c",
            "printf '[general]\\nbars = %d\\nframerate = %d\\n[input]\\nmethod = pipewire\\nsource = auto\\n[output]\\nmethod = raw\\nraw_target = /dev/stdout\\ndata_format = ascii\\nascii_max_range = 1000\\n' "
            + win.barCount + " " + Math.min(30, Math.max(15, Config.visualizerFps))
            + " > " + win.cavaConfigPath
        ]
        onExited: (code, status) => {
            if (code === 0 && win.visible)
                cavaProc.running = true;
        }
    }

    Process {
        id: cavaProc
        command: ["cava", "-p", win.cavaConfigPath]
        stdout: SplitParser {
            splitMarker: "\n"
            onRead: line => {
                const raw = line.trim();
                if (!raw)
                    return;
                const parts = raw.split(";");
                const len = Math.min(win.barCount, parts.length);
                win.ensureArrays();
                let sum = 0;
                const next = win.targetLevels.slice();
                for (let i = 0; i < len; i++) {
                    const v = parseInt(parts[i], 10);
                    const norm = isNaN(v) ? 0 : Math.max(0, Math.min(1, v / 1000.0));
                    next[i] = norm;
                    sum += norm;
                }
                win.targetLevels = next;
                win.audioEnergy = len > 0 ? sum / len : 0;
            }
        }
    }

    Timer {
        interval: Math.max(33, Math.round(1000 / Math.min(30, Math.max(15, Config.visualizerFps))))
        running: win.visible
        repeat: true
        onTriggered: {
            win.ensureArrays();
            win.phase += 0.045;
            const s = win.smoothLevels.slice();
            const isIdle = win.audioEnergy < 0.008;
            for (let i = 0; i < win.barCount; i++) {
                let target = win.targetLevels[i];
                if (isIdle && Config.visualizerIdleWave) {
                    const u = i / Math.max(1, win.barCount - 1);
                    const env = Math.sin(u * Math.PI);
                    target = (0.04 + 0.055 * (0.5 + 0.5 * Math.sin(u * Math.PI * 3.0 + win.phase))) * env;
                }
                s[i] = s[i] + (target - s[i]) * 0.24;
            }
            win.smoothLevels = s;
            waveCanvas.requestPaint();
        }
    }

    Canvas {
        id: waveCanvas
        anchors.fill: parent
        renderTarget: Canvas.Image
        renderStrategy: Canvas.Cooperative

        onPaint: {
            const ctx = getContext("2d");
            const w = width;
            const h = height;
            ctx.clearRect(0, 0, w, h);

            const n = win.smoothLevels.length;
            if (n < 2)
                return;

            let peak = 0;
            for (let i = 0; i < n; i++) {
                if (win.smoothLevels[i] > peak)
                    peak = win.smoothLevels[i];
            }
            if (peak < 0.01)
                return;

            const baseY = h - 4;
            const maxAmp = h - 18;
            const stepX = w / (n - 1);

            function drawWave(scale, phaseOffset, fillAlpha, strokeAlpha, strokeWidth) {
                ctx.beginPath();
                ctx.moveTo(0, baseY);

                const pts = [];
                for (let i = 0; i < n; i++) {
                    const x = i * stepX;
                    const waveMod = phaseOffset === 0 ? 1.0 : (0.85 + 0.15 * Math.sin(win.phase + i * 0.25 + phaseOffset));
                    const y = baseY - Math.max(2, win.smoothLevels[i] * maxAmp * scale * waveMod);
                    pts.push({ x: x, y: y });
                }

                ctx.lineTo(pts[0].x, pts[0].y);
                for (let i = 0; i < pts.length - 1; i++) {
                    const midX = (pts[i].x + pts[i + 1].x) * 0.5;
                    const midY = (pts[i].y + pts[i + 1].y) * 0.5;
                    ctx.quadraticCurveTo(pts[i].x, pts[i].y, midX, midY);
                }
                const last = pts[pts.length - 1];
                ctx.lineTo(last.x, last.y);
                ctx.lineTo(w, baseY);
                ctx.closePath();

                if (Config.visualizerGradient) {
                    const grad = ctx.createLinearGradient(0, baseY - maxAmp, w, baseY);
                    grad.addColorStop(0.0, Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, fillAlpha));
                    grad.addColorStop(0.5, Qt.rgba(Theme.secondary.r, Theme.secondary.g, Theme.secondary.b, fillAlpha * 0.9));
                    grad.addColorStop(1.0, Qt.rgba(Theme.tertiary.r, Theme.tertiary.g, Theme.tertiary.b, fillAlpha));
                    ctx.fillStyle = grad;
                } else {
                    ctx.fillStyle = Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, fillAlpha);
                }
                ctx.fill();

                ctx.beginPath();
                ctx.moveTo(pts[0].x, pts[0].y);
                for (let i = 0; i < pts.length - 1; i++) {
                    const midX = (pts[i].x + pts[i + 1].x) * 0.5;
                    const midY = (pts[i].y + pts[i + 1].y) * 0.5;
                    ctx.quadraticCurveTo(pts[i].x, pts[i].y, midX, midY);
                }
                ctx.lineTo(last.x, last.y);

                if (Config.visualizerGradient) {
                    const sGrad = ctx.createLinearGradient(0, 0, w, 0);
                    sGrad.addColorStop(0.0, Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, strokeAlpha));
                    sGrad.addColorStop(0.5, Qt.rgba(Theme.tertiary.r, Theme.tertiary.g, Theme.tertiary.b, strokeAlpha));
                    sGrad.addColorStop(1.0, Qt.rgba(Theme.secondary.r, Theme.secondary.g, Theme.secondary.b, strokeAlpha));
                    ctx.strokeStyle = sGrad;
                } else {
                    ctx.strokeStyle = Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, strokeAlpha);
                }
                ctx.lineWidth = strokeWidth;
                ctx.stroke();
            }

            drawWave(0.68, 1.8, 0.16, 0.35, 1.5);
            drawWave(1.0, 0.0, 0.28, 0.92, 2.5);
        }
    }
}
