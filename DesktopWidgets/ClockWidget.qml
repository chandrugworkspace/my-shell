import QtQuick
import Quickshell
import Quickshell.Wayland
import ".."
import "../Services"

PanelWindow {
    id: win

    required property ShellScreen modelData
    screen: modelData
    visible: Config.clockEnabled

    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "my-shell-clock"
    exclusionMode: ExclusionMode.Ignore

    anchors {
        top: true
        left: true
    }
    margins {
        top: Math.max(0, Config.clockY)
        left: Math.max(0, Config.clockX)
    }

    implicitWidth: clockCard.implicitWidth + 4
    implicitHeight: clockCard.implicitHeight + 4
    color: "transparent"

    property string timeStr: ""
    property string secStr: ""
    property string dateStr: ""
    property string dayStr: ""

    function updateTime() {
        const now = new Date();
        win.timeStr = Qt.formatDateTime(now, Config.clock24h ? "HH:mm" : "hh:mm");
        win.secStr = Qt.formatDateTime(now, Config.clock24h ? "ss" : "AP");
        win.dayStr = Qt.formatDateTime(now, "dddd").toUpperCase();
        win.dateStr = Qt.formatDateTime(now, "d MMMM yyyy");
    }

    Timer {
        interval: 1000
        running: win.visible
        repeat: true
        triggeredOnStart: true
        onTriggered: win.updateTime()
    }

    Rectangle {
        id: clockCard
        anchors.centerIn: parent
        implicitWidth: contentCol.implicitWidth + 44
        implicitHeight: contentCol.implicitHeight + 30
        radius: Theme.radiusXl
        color: Qt.rgba(Theme.surfaceContainerLowest.r, Theme.surfaceContainerLowest.g, Theme.surfaceContainerLowest.b, 0.42)
        border.width: 1
        border.color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.25)

        Column {
            id: contentCol
            anchors.centerIn: parent
            spacing: 2

            Row {
                spacing: 8
                Text {
                    text: win.timeStr
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeClock
                    font.weight: Font.Bold
                    color: Theme.primary
                    style: Text.Outline
                    styleColor: Qt.rgba(Theme.surfaceContainerLowest.r, Theme.surfaceContainerLowest.g, Theme.surfaceContainerLowest.b, 0.45)
                }
                Text {
                    anchors.baseline: parent.children[0].baseline
                    text: win.secStr
                    font.family: Theme.fontFamily
                    font.pixelSize: 18
                    font.weight: Font.DemiBold
                    color: Theme.secondary
                }
            }

            Rectangle {
                width: 48
                height: 2
                radius: 1
                color: Theme.tertiary
                opacity: 0.85
            }

            Item { width: 1; height: 4 }

            Text {
                text: win.dayStr + "  •  " + win.dateStr
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeMd
                font.weight: Font.Medium
                font.letterSpacing: 1.2
                color: Theme.onSurface
            }
        }
    }
}
