import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import ".."
import "../Services"

PanelWindow {
    id: bar

    required property ShellScreen modelData
    property var shellRoot: null

    screen: modelData
    anchors {
        top: true
        left: true
        right: true
    }
    implicitHeight: Config.barHeight
    exclusiveZone: Config.barHeight
    color: "transparent"

    property string clockTime: ""
    property string clockDate: ""

    function updateClock() {
        const now = new Date();
        clockTime = Qt.formatDateTime(now, Config.clock24h ? "HH:mm" : "hh:mm AP");
        clockDate = Qt.formatDateTime(now, "ddd d MMM");
    }

    Timer {
        interval: 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: bar.updateClock()
    }

    Rectangle {
        id: barBg
        anchors.fill: parent
        anchors.topMargin: 3
        anchors.leftMargin: 8
        anchors.rightMargin: 8
        anchors.bottomMargin: 2
        radius: Theme.radiusPill
        color: Qt.rgba(Theme.surfaceContainerLowest.r, Theme.surfaceContainerLowest.g, Theme.surfaceContainerLowest.b, 0.86)
        border.width: 1
        border.color: Theme.border

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 8
            anchors.rightMargin: 10
            spacing: 8

            RowLayout {
                Layout.alignment: Qt.AlignVCenter
                spacing: 6

                Rectangle {
                    id: quickBtn
                    Layout.preferredWidth: 24
                    Layout.preferredHeight: 22
                    radius: Theme.radiusPill
                    color: quickMouse.containsMouse ? Theme.primaryContainer : Theme.surfaceContainerHigh

                    Text {
                        anchors.centerIn: parent
                        text: "󰣇"
                        font.family: Theme.fontFamily
                        font.pixelSize: 13
                        color: quickMouse.containsMouse ? Theme.onPrimaryContainer : Theme.primary
                    }

                    MouseArea {
                        id: quickMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (bar.shellRoot)
                                bar.shellRoot.quickSettingsOpen = !bar.shellRoot.quickSettingsOpen;
                        }
                    }
                }

                Rectangle {
                    Layout.preferredWidth: 1
                    Layout.preferredHeight: 14
                    color: Theme.border
                }

                Workspaces {}
            }

            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                Text {
                    anchors.centerIn: parent
                    width: Math.min(parent.width - 16, implicitWidth)
                    elide: Text.ElideRight
                    text: (Hyprland.activeToplevel && Hyprland.activeToplevel.title)
                        ? Hyprland.activeToplevel.title
                        : (bar.clockDate + "  •  " + bar.clockTime)
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSm
                    font.weight: Font.Medium
                    color: Theme.onSurfaceVariant
                }
            }

            RowLayout {
                Layout.alignment: Qt.AlignVCenter
                spacing: 6

                SysTray {
                    hostWindow: bar
                }

                Rectangle {
                    id: clipBtn
                    Layout.preferredWidth: 24
                    Layout.preferredHeight: 22
                    radius: Theme.radiusPill
                    color: clipMouse.containsMouse ? Theme.surfaceContainerHighest : Theme.surfaceContainer

                    Text {
                        anchors.centerIn: parent
                        text: "󰅌"
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                        color: clipMouse.containsMouse ? Theme.primary : Theme.onSurface
                    }

                    MouseArea {
                        id: clipMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (bar.shellRoot)
                                bar.shellRoot.clipboardOpen = !bar.shellRoot.clipboardOpen;
                        }
                    }
                }

                Rectangle {
                    id: audioPill
                    Layout.preferredHeight: 22
                    Layout.preferredWidth: audioRow.implicitWidth + 14
                    radius: Theme.radiusPill
                    color: audioMouse.containsMouse ? Theme.surfaceContainerHighest : Theme.surfaceContainer

                    RowLayout {
                        id: audioRow
                        anchors.centerIn: parent
                        spacing: 4

                        Text {
                            text: Audio.icon()
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            color: Audio.muted ? Theme.error : Theme.primary
                        }
                        Text {
                            text: Audio.muted ? "Mute" : Audio.volumePercent + "%"
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeXs
                            color: Theme.onSurface
                        }
                    }

                    MouseArea {
                        id: audioMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        cursorShape: Qt.PointingHandCursor
                        onClicked: mouse => {
                            if (mouse.button === Qt.RightButton)
                                Audio.cycleSink();
                            else
                                Audio.toggleMute();
                        }
                        onWheel: wheel => {
                            Audio.adjustVolume(wheel.angleDelta.y > 0 ? 5 : -5);
                        }
                    }
                }

                Rectangle {
                    id: netPill
                    Layout.preferredHeight: 22
                    Layout.preferredWidth: netRow.implicitWidth + 12
                    radius: Theme.radiusPill
                    color: netMouse.containsMouse ? Theme.surfaceContainerHighest : Theme.surfaceContainer

                    RowLayout {
                        id: netRow
                        anchors.centerIn: parent
                        spacing: 4

                        Text {
                            text: Network.icon()
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            color: Network.connected ? Theme.secondary : Theme.onSurfaceVariant
                        }
                        Text {
                            text: Network.connected ? (Network.connectionType === "ethernet" ? "ETH" : (Network.signalStrength + "%")) : "Off"
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeXs
                            color: Theme.onSurface
                        }
                    }

                    MouseArea {
                        id: netMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Network.toggleWifi()
                    }
                }

                Rectangle {
                    id: batPill
                    visible: SystemState.hasBattery
                    Layout.preferredHeight: 22
                    Layout.preferredWidth: batRow.implicitWidth + 12
                    radius: Theme.radiusPill
                    color: Theme.surfaceContainer

                    RowLayout {
                        id: batRow
                        anchors.centerIn: parent
                        spacing: 4

                        Text {
                            text: SystemState.batteryIcon()
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            color: SystemState.lowBattery ? Theme.error : (SystemState.charging ? Theme.tertiary : Theme.primary)
                        }
                        Text {
                            text: SystemState.batteryPercent + "%"
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeXs
                            color: SystemState.lowBattery ? Theme.error : Theme.onSurface
                        }
                    }
                }

                Rectangle {
                    id: clockPill
                    Layout.preferredHeight: 22
                    Layout.preferredWidth: clockText.implicitWidth + 16
                    radius: Theme.radiusPill
                    color: clockMouse.containsMouse ? Theme.primaryContainer : Theme.surfaceContainerHigh

                    Text {
                        id: clockText
                        anchors.centerIn: parent
                        text: bar.clockTime
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeXs
                        font.weight: Font.Bold
                        color: clockMouse.containsMouse ? Theme.onPrimaryContainer : Theme.onSurface
                    }

                    MouseArea {
                        id: clockMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (bar.shellRoot)
                                bar.shellRoot.settingsOpen = !bar.shellRoot.settingsOpen;
                        }
                    }
                }
            }
        }
    }
}
