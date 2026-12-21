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
    property bool networkOpen: false
    property bool audioOpen: false
    property bool quickSettingsOpen: false
    property bool dndEnabled: false

    function closeAllPopups() {
        root.launcherOpen = false;
        root.clipboardOpen = false;
        root.settingsOpen = false;
        root.networkOpen = false;
        root.audioOpen = false;
        root.quickSettingsOpen = false;
    }

    function toggleSettings() {
        const next = !root.settingsOpen;
        root.closeAllPopups();
        root.settingsOpen = next;
    }

    function toggleClipboard() {
        const next = !root.clipboardOpen;
        root.closeAllPopups();
        root.clipboardOpen = next;
    }

    function toggleLauncher() {
        const next = !root.launcherOpen;
        root.closeAllPopups();
        root.launcherOpen = next;
    }

    function toggleNetworkPopup() {
        const next = !root.networkOpen;
        root.closeAllPopups();
        root.networkOpen = next;
    }

    function toggleQuickSettings() {
        const next = !root.quickSettingsOpen;
        root.closeAllPopups();
        root.quickSettingsOpen = next;
    }

    function toggleAudioPopup() {
        const next = !root.audioOpen;
        root.closeAllPopups();
        root.audioOpen = next;
    }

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

    NetworkPopup {
        shellRoot: root
    }

    AudioPopup {
        shellRoot: root
    }

    QuickSettings {
        shellRoot: root
    }

    Osd {
        id: osdOverlay
    }

    ScreenshotOverlay {
        id: screenshotOverlay
    }

    Notifications {
        id: notificationsOverlay
        shellRoot: root
    }

    Launcher {
        shellRoot: root
    }

    IpcHandler {
        target: "launcher"
        function toggle() { root.toggleLauncher(); }
    }

    IpcHandler {
        target: "clipboard"
        function toggle() { root.toggleClipboard(); }
    }

    IpcHandler {
        target: "settings"
        function toggle() { root.toggleSettings(); }
    }

    IpcHandler {
        target: "quicksettings"
        function toggle() { root.toggleQuickSettings(); }
    }

    IpcHandler {
        target: "network"
        function toggle() { root.toggleNetworkPopup(); }
    }

    IpcHandler {
        target: "audio"
        function toggle() { root.toggleAudioPopup(); }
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
        target: "screenshot"
        function flash(path: string) { screenshotOverlay.trigger(path); }
        function flashOnly() { screenshotOverlay.trigger(""); }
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
