pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string homeDir: Quickshell.env("HOME")
    readonly property string configPath: root.homeDir + "/.config/quickshell/my-shell/config.json"

    property bool loaded: false
    property string wallpaperPath: root.homeDir + "/Pictures/Wallpapers/iron-man-the-most-powerful-hero-nx.webp"
    property string colorMode: "dark"
    property string schemeType: "scheme-tonal-spot"
    property bool autoColorSync: true
    property int barHeight: 36
    property int osdTimeout: 1800
    property int notificationTimeout: 5000
    property bool notificationSoundEnabled: true
    property string notificationSoundPath: "/usr/share/sounds/freedesktop/stereo/message-new-instant.oga"

    property bool clockEnabled: true
    property real clockX: 48
    property real clockY: 88
    property bool clock24h: false

    property bool visualizerEnabled: true
    property real visualizerX: 86
    property real visualizerY: 660
    property real visualizerWidth: 1280
    property real visualizerHeight: 190
    property int visualizerBars: 64
    property int visualizerFps: 60
    property bool visualizerIdleWave: true
    property bool visualizerGradient: true

    property string cachedPaletteJson: ""

    signal configLoaded()

    function toObject() {
        return {
            wallpaperPath: root.wallpaperPath,
            colorMode: root.colorMode,
            schemeType: root.schemeType,
            autoColorSync: root.autoColorSync,
            barHeight: root.barHeight,
            osdTimeout: root.osdTimeout,
            notificationTimeout: root.notificationTimeout,
            notificationSoundEnabled: root.notificationSoundEnabled,
            notificationSoundPath: root.notificationSoundPath,
            widgets: {
                clock: {
                    enabled: root.clockEnabled,
                    x: Math.round(root.clockX),
                    y: Math.round(root.clockY),
                    format24h: root.clock24h
                },
                visualizer: {
                    enabled: root.visualizerEnabled,
                    x: Math.round(root.visualizerX),
                    y: Math.round(root.visualizerY),
                    width: Math.round(root.visualizerWidth),
                    height: Math.round(root.visualizerHeight),
                    bars: root.visualizerBars,
                    fps: root.visualizerFps,
                    idleWave: root.visualizerIdleWave,
                    gradient: root.visualizerGradient
                }
            }
        };
    }

    function applyObject(data) {
        if (!data || typeof data !== "object")
            return;
        if (typeof data.wallpaperPath === "string")
            root.wallpaperPath = data.wallpaperPath;
        if (typeof data.colorMode === "string")
            root.colorMode = data.colorMode;
        if (typeof data.schemeType === "string")
            root.schemeType = data.schemeType;
        if (typeof data.autoColorSync === "boolean")
            root.autoColorSync = data.autoColorSync;
        if (typeof data.barHeight === "number")
            root.barHeight = data.barHeight;
        if (typeof data.osdTimeout === "number")
            root.osdTimeout = data.osdTimeout;
        if (typeof data.notificationTimeout === "number")
            root.notificationTimeout = data.notificationTimeout;
        if (typeof data.notificationSoundEnabled === "boolean")
            root.notificationSoundEnabled = data.notificationSoundEnabled;
        if (typeof data.notificationSoundPath === "string")
            root.notificationSoundPath = data.notificationSoundPath;

        const widgets = data.widgets;
        if (widgets && typeof widgets === "object") {
            if (widgets.clock && typeof widgets.clock === "object") {
                if (typeof widgets.clock.enabled === "boolean")
                    root.clockEnabled = widgets.clock.enabled;
                if (typeof widgets.clock.x === "number")
                    root.clockX = widgets.clock.x;
                if (typeof widgets.clock.y === "number")
                    root.clockY = widgets.clock.y;
                if (typeof widgets.clock.format24h === "boolean")
                    root.clock24h = widgets.clock.format24h;
            }
            if (widgets.visualizer && typeof widgets.visualizer === "object") {
                if (typeof widgets.visualizer.enabled === "boolean")
                    root.visualizerEnabled = widgets.visualizer.enabled;
                if (typeof widgets.visualizer.x === "number")
                    root.visualizerX = widgets.visualizer.x;
                if (typeof widgets.visualizer.y === "number")
                    root.visualizerY = widgets.visualizer.y;
                if (typeof widgets.visualizer.width === "number")
                    root.visualizerWidth = widgets.visualizer.width;
                if (typeof widgets.visualizer.height === "number")
                    root.visualizerHeight = widgets.visualizer.height;
                if (typeof widgets.visualizer.bars === "number")
                    root.visualizerBars = widgets.visualizer.bars;
                if (typeof widgets.visualizer.fps === "number")
                    root.visualizerFps = widgets.visualizer.fps;
                if (typeof widgets.visualizer.idleWave === "boolean")
                    root.visualizerIdleWave = widgets.visualizer.idleWave;
                if (typeof widgets.visualizer.gradient === "boolean")
                    root.visualizerGradient = widgets.visualizer.gradient;
            }
        }
    }

    function save() {
        configFile.setText(JSON.stringify(root.toObject(), null, 2) + "\n");
    }

    FileView {
        id: configFile
        path: root.configPath
        blockLoading: false
        watchChanges: false
        onLoaded: {
            try {
                const parsed = JSON.parse(configFile.text());
                root.applyObject(parsed);
            } catch (e) {
            }
            root.loaded = true;
            root.configLoaded();
        }
        onLoadFailed: error => {
            root.loaded = true;
            root.save();
            root.configLoaded();
        }
    }
}
