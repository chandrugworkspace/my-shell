import QtQuick
import Quickshell
import Quickshell.Wayland
import "../Services"

PanelWindow {
    id: win

    required property ShellScreen modelData
    screen: modelData
    visible: !Wallpaper.isVideo(Config.wallpaperPath) && Config.wallpaperPath !== ""

    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.namespace: "my-shell-wallpaper"
    exclusionMode: ExclusionMode.Ignore

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "#080708"

    Image {
        anchors.fill: parent
        fillMode: Image.PreserveAspectCrop
        asynchronous: false
        cache: true
        smooth: true
        source: (!Wallpaper.isVideo(Config.wallpaperPath) && Config.wallpaperPath)
            ? ("file://" + Config.wallpaperPath)
            : ""
    }
}
