import QtQuick
import Quickshell
import Quickshell.Io
import "./Services"
import "./Bar"
import "./DesktopWidgets"
import "./Settings"
import "./Overlays"
import "./Launcher"

ShellRoot {
    id: root

    property bool launcherOpen: false
    property bool clipboardOpen: false
    property bool settingsOpen: false
    property bool quickSettingsOpen: false

    function testNotificationSound() {
        notificationsOverlay.playTestSound();
    }

    Component.onCompleted: {
        if (Config.loaded)
            Wallpaper.syncCurrent();
    }

    Variants {
        model: Quickshell.screens

        Bar {
            shellRoot: root
        }
    }

    Variants {
        model: Quickshell.screens

        ClockWidget {}
    }

    Variants {
        model: Quickshell.screens

        WaveVisualizer {}
    }

    SettingsWindow {
        shellRoot: root
    }

    ClipboardPopup {
        shellRoot: root
    }

    Osd {
        id: osdOverlay
    }

    Notifications {
        id: notificationsOverlay
    }

    Launcher {
        shellRoot: root
    }

    IpcHandler {
        target: "launcher"
        function toggle() { root.launcherOpen = !root.launcherOpen; }
    }

    IpcHandler {
        target: "clipboard"
        function toggle() { root.clipboardOpen = !root.clipboardOpen; }
    }

    IpcHandler {
        target: "settings"
        function toggle() { root.settingsOpen = !root.settingsOpen; }
    }

    IpcHandler {
        target: "quicksettings"
        function toggle() { root.settingsOpen = !root.settingsOpen; }
    }

    IpcHandler {
        target: "visualizer"
        function toggle() {
            Config.visualizerEnabled = !Config.visualizerEnabled;
            Config.save();
        }
    }

    IpcHandler {
        target: "clock"
        function toggle() {
            Config.clockEnabled = !Config.clockEnabled;
            Config.save();
        }
    }

    IpcHandler {
        target: "osd"
        function brightness(percent: int) { osdOverlay.showBrightness(percent); }
        function volume(percent: int) { osdOverlay.showVolume(percent, Audio.muted); }
    }

    IpcHandler {
        target: "notifications"
        function test() { notificationsOverlay.playTestSound(); }
    }

    IpcHandler {
        target: "wallpaper"
        function set(path: string) { Wallpaper.apply(path); }
        function sync() { Wallpaper.syncCurrent(); }
    }
}
