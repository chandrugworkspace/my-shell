import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import ".."
import "../Services"

PanelWindow {
    id: win

    property string osdIcon: "󰕾"
    property int osdValue: 0
    property bool osdMuted: false
    property string osdLabel: "Volume"
    property bool showing: false

    visible: win.showing

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "my-shell-osd"
    exclusionMode: ExclusionMode.Ignore

    anchors {
        bottom: true
    }
    margins {
        bottom: 64
    }

    implicitWidth: 260
    implicitHeight: 54
    color: "transparent"

    function showVolume(percent, muted) {
        win.osdLabel = "Volume";
        win.osdValue = Math.max(0, Math.min(100, percent));
        win.osdMuted = muted;
        win.osdIcon = muted ? "󰖁" : (percent < 35 ? "󰕿" : (percent < 70 ? "󰖀" : "󰕾"));
        win.showing = true;
        hideTimer.restart();
    }

    function showBrightness(percent) {
        win.osdLabel = "Brightness";
        win.osdValue = Math.max(0, Math.min(100, percent));
        win.osdMuted = false;
        win.osdIcon = percent < 35 ? "󰃞" : (percent < 70 ? "󰃟" : "󰃠");
        win.showing = true;
        hideTimer.restart();
    }

    Connections {
        target: Audio
        function onVolumeChangedByUser(percent, muted) {
            win.showVolume(percent, muted);
        }
    }

    Timer {
        id: hideTimer
        interval: Config.osdTimeout
        onTriggered: win.showing = false
    }

    Rectangle {
        anchors.fill: parent
        radius: Theme.radiusPill
        color: Qt.rgba(Theme.surfaceContainerLowest.r, Theme.surfaceContainerLowest.g, Theme.surfaceContainerLowest.b, 0.92)
        border.width: 1
        border.color: Theme.borderStrong

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 18
            anchors.rightMargin: 18
            spacing: 12

            Text {
                text: win.osdIcon
                font.family: Theme.fontFamily
                font.pixelSize: 18
                color: win.osdMuted ? Theme.error : Theme.primary
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 8
                radius: 4
                color: Theme.surfaceContainerHigh

                Rectangle {
                    width: parent.width * (win.osdValue / 100.0)
                    height: parent.height
                    radius: 4
                    color: win.osdMuted ? Theme.error : Theme.primary

                    Behavior on width {
                        NumberAnimation { duration: 100; easing.type: Easing.OutCubic }
                    }
                }
            }

            Text {
                Layout.preferredWidth: 38
                horizontalAlignment: Text.AlignRight
                text: win.osdMuted ? "Mute" : (win.osdValue + "%")
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeXs
                font.weight: Font.Bold
                color: win.osdMuted ? Theme.error : Theme.onSurface
            }
        }
    }
}
