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
    property int barHeight: 42
    property string barStyle: "island"
    property string launcherStyle: "hero"
    property bool launcherFollowWallpaper: true
    property string launcherBannerPath: ""
    property string lockscreenWallpaperPath: ""
    property bool lockscreenFollowDesktop: true
    property int kbdBacklightLevel: 100
    property bool kbdAutoOffOnBattery: true
    property int osdTimeout: 1800
    property int notificationTimeout: 4000
    property bool notificationSoundEnabled: true
    property string notificationSoundPath: "/usr/share/sounds/freedesktop/stereo/message-new-instant.oga"

    property bool clockEnabled: false
    property real clockX: 48
    property real clockY: 88
    property bool clock24h: false

    property bool visualizerEnabled: true
    property real visualizerX: 86
    property real visualizerY: 660
    property real visualizerWidth: 1280
    property real visualizerHeight: 190
    property int visualizerBars: 64
    property int visualizerFps: 30
    property bool visualizerIdleWave: true
    property bool visualizerGradient: true
    property string eqPreset: "Flat"
    property var eqBands: [0, 0, 0, 0, 0, 0, 0]

    property string cachedPaletteJson: ""
    property var recentChanges: []

    signal configLoaded()

    function toObject() {
        return {
            wallpaperPath: root.wallpaperPath,
            colorMode: root.colorMode,
            schemeType: root.schemeType,
            autoColorSync: root.autoColorSync,
            barHeight: root.barHeight,
            barStyle: root.barStyle,
            launcherStyle: root.launcherStyle,
            launcherFollowWallpaper: root.launcherFollowWallpaper,
            launcherBannerPath: root.launcherBannerPath,
            lockscreenWallpaperPath: root.lockscreenWallpaperPath,
            lockscreenFollowDesktop: root.lockscreenFollowDesktop,
            kbdBacklightLevel: root.kbdBacklightLevel,
            kbdAutoOffOnBattery: root.kbdAutoOffOnBattery,
            osdTimeout: root.osdTimeout,
            notificationTimeout: root.notificationTimeout,
            notificationSoundEnabled: root.notificationSoundEnabled,
            notificationSoundPath: root.notificationSoundPath,
            eqPreset: root.eqPreset,
            eqBands: root.eqBands,
            recentChanges: root.recentChanges,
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
        if (typeof data.barStyle === "string")
            root.barStyle = data.barStyle;
        if (typeof data.launcherStyle === "string")
            root.launcherStyle = data.launcherStyle;
        if (typeof data.launcherFollowWallpaper === "boolean")
            root.launcherFollowWallpaper = data.launcherFollowWallpaper;
        if (typeof data.launcherBannerPath === "string")
            root.launcherBannerPath = data.launcherBannerPath;
        if (typeof data.lockscreenWallpaperPath === "string")
            root.lockscreenWallpaperPath = data.lockscreenWallpaperPath;
        if (typeof data.lockscreenFollowDesktop === "boolean")
            root.lockscreenFollowDesktop = data.lockscreenFollowDesktop;
        if (typeof data.kbdBacklightLevel === "number")
            root.kbdBacklightLevel = Math.max(0, Math.min(100, Math.round(data.kbdBacklightLevel)));
        if (typeof data.kbdAutoOffOnBattery === "boolean")
            root.kbdAutoOffOnBattery = data.kbdAutoOffOnBattery;
        if (typeof data.osdTimeout === "number")
            root.osdTimeout = data.osdTimeout;
        if (typeof data.notificationTimeout === "number")
            root.notificationTimeout = data.notificationTimeout;
        if (typeof data.notificationSoundEnabled === "boolean")
            root.notificationSoundEnabled = data.notificationSoundEnabled;
        if (typeof data.notificationSoundPath === "string")
            root.notificationSoundPath = data.notificationSoundPath;
        if (typeof data.eqPreset === "string")
            root.eqPreset = data.eqPreset;
        if (Array.isArray(data.eqBands) && data.eqBands.length === 7)
            root.eqBands = data.eqBands.map(v => Math.max(-12, Math.min(12, Number(v) || 0)));
        if (Array.isArray(data.recentChanges))
            root.recentChanges = data.recentChanges.slice(0, 8);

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

    function recordChange(label, key, oldVal, newVal) {
        if (oldVal === newVal)
            return;
        const copy = root.recentChanges.slice();
        copy.unshift({
            label: label,
            key: key,
            oldVal: oldVal,
            newVal: newVal
        });
        if (copy.length > 6)
            copy.length = 6;
        root.recentChanges = copy;
        root.save();
    }

    function undoChange(idx) {
        if (idx < 0 || idx >= root.recentChanges.length)
            return;
        const item = root.recentChanges[idx];
        const k = item.key;
        const v = item.oldVal;
        if (k === "schemeType") root.schemeType = String(v);
        else if (k === "autoColorSync") root.autoColorSync = !!v;
        else if (k === "clockEnabled") root.clockEnabled = !!v;
        else if (k === "clock24h") root.clock24h = !!v;
        else if (k === "visualizerEnabled") root.visualizerEnabled = !!v;
        else if (k === "visualizerIdleWave") root.visualizerIdleWave = !!v;
        else if (k === "visualizerGradient") root.visualizerGradient = !!v;
        else if (k === "visualizerBars") root.visualizerBars = Number(v);
        else if (k === "notificationSoundEnabled") root.notificationSoundEnabled = !!v;
        else if (k === "wallpaperPath") root.wallpaperPath = String(v);
        else if (k === "barStyle") root.barStyle = String(v);
        else if (k === "launcherStyle") root.launcherStyle = String(v);
        else if (k === "launcherFollowWallpaper") root.launcherFollowWallpaper = !!v;
        else if (k === "launcherBannerPath") root.launcherBannerPath = String(v);
        else if (k === "lockscreenFollowDesktop") root.lockscreenFollowDesktop = !!v;
        else if (k === "lockscreenWallpaperPath") root.lockscreenWallpaperPath = String(v);
        const copy = root.recentChanges.slice();
        copy.splice(idx, 1);
        root.recentChanges = copy;
        root.save();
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
