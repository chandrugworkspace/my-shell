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
    implicitHeight: 42
    exclusiveZone: 42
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

    Item {
        anchors.fill: parent
        anchors.topMargin: 6
        anchors.leftMargin: 10
        anchors.rightMargin: 10
        anchors.bottomMargin: 2

        Rectangle {
            id: leftIsland
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            height: 34
            width: leftRow.implicitWidth + 16
            radius: height / 2
            color: Qt.rgba(Theme.surfaceContainerLowest.r, Theme.surfaceContainerLowest.g, Theme.surfaceContainerLowest.b, 0.88)
            border.width: 1
            border.color: Theme.border

            RowLayout {
                id: leftRow
                anchors.centerIn: parent
                spacing: 6

                Rectangle {
                    Layout.preferredWidth: 24
                    Layout.preferredHeight: 24
                    radius: 12
                    color: quickMouse.containsMouse ? Theme.primaryContainer : Theme.surfaceContainerHigh

                    Text {
                        anchors.centerIn: parent
                        text: "󰣇"
                        font.family: Theme.fontFamily
                        font.pixelSize: 13
                        color: quickMouse.containsMouse ? Theme.fgPrimaryContainer : Theme.primary
                    }

                    MouseArea {
                        id: quickMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (bar.shellRoot)
                                bar.shellRoot.toggleQuickSettings();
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
        }

        Rectangle {
            id: centerIsland
            anchors.centerIn: parent
            height: 34
            width: Math.min(Math.max(centerRow.implicitWidth + 28, 170), parent.width - leftIsland.width - rightIsland.width - 28)
            radius: height / 2
            color: Qt.rgba(Theme.surfaceContainerLowest.r, Theme.surfaceContainerLowest.g, Theme.surfaceContainerLowest.b, 0.88)
            border.width: 1
            border.color: centerMouse.containsMouse ? Theme.primary : Theme.border

            RowLayout {
                id: centerRow
                anchors.centerIn: parent
                spacing: 8
                width: Math.min(implicitWidth, parent.width - 20)

                Text {
                    text: bar.clockTime
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSm
                    font.weight: Font.Bold
                    color: Theme.primary
                }

                Rectangle {
                    Layout.preferredWidth: 4
                    Layout.preferredHeight: 4
                    radius: 2
                    color: Theme.secondary
                }

                Text {
                    elide: Text.ElideRight
                    text: (Hyprland.activeToplevel && Hyprland.activeToplevel.title)
                        ? Hyprland.activeToplevel.title
                        : bar.clockDate
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeXs
                    font.weight: Font.Medium
                    color: Theme.fg
                    Layout.maximumWidth: 260
                }
            }

            MouseArea {
                id: centerMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (bar.shellRoot)
                        bar.shellRoot.toggleSettings();
                }
            }
        }

        Rectangle {
            id: rightIsland
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            height: 34
            width: rightRow.implicitWidth + 16
            radius: height / 2
            color: Qt.rgba(Theme.surfaceContainerLowest.r, Theme.surfaceContainerLowest.g, Theme.surfaceContainerLowest.b, 0.88)
            border.width: 1
            border.color: Theme.border

            RowLayout {
                id: rightRow
                anchors.centerIn: parent
                spacing: 6

                SysTray {
                    hostWindow: bar
                }

                Rectangle {
                    Layout.preferredWidth: 24
                    Layout.preferredHeight: 24
                    radius: 12
                    color: clipMouse.containsMouse ? Theme.surfaceContainerHighest : Theme.surfaceContainer

                    Text {
                        anchors.centerIn: parent
                        text: "󰅌"
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                        color: clipMouse.containsMouse ? Theme.primary : Theme.fg
                    }

                    MouseArea {
                        id: clipMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (bar.shellRoot)
                                bar.shellRoot.toggleClipboard();
                        }
                    }
                }

                Rectangle {
                    Layout.preferredHeight: 24
                    Layout.preferredWidth: audioRow.implicitWidth + 14
                    radius: 12
                    color: (bar.shellRoot && bar.shellRoot.audioOpen)
                        ? Theme.primaryContainer
                        : (audioMouse.containsMouse ? Theme.surfaceContainerHighest : Theme.surfaceContainer)

                    RowLayout {
                        id: audioRow
                        anchors.centerIn: parent
                        spacing: 4

                        Text {
                            text: Audio.icon()
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            color: Audio.muted
                                ? Theme.error
                                : ((bar.shellRoot && bar.shellRoot.audioOpen) ? Theme.fgPrimaryContainer : Theme.primary)
                        }
                        Text {
                            text: Audio.muted ? "Mute" : Audio.volumePercent + "%"
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeXs
                            font.weight: Font.Medium
                            color: (bar.shellRoot && bar.shellRoot.audioOpen) ? Theme.fgPrimaryContainer : Theme.fg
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
                                Audio.toggleMute();
                            else if (bar.shellRoot)
                                bar.shellRoot.toggleAudioPopup();
                        }
                        onWheel: wheel => {
                            Audio.adjustVolume(wheel.angleDelta.y > 0 ? 5 : -5);
                        }
                    }
                }

                Rectangle {
                    Layout.preferredHeight: 24
                    Layout.preferredWidth: netRow.implicitWidth + 14
                    radius: 12
                    color: (bar.shellRoot && bar.shellRoot.networkOpen)
                        ? Theme.primaryContainer
                        : (netMouse.containsMouse ? Theme.surfaceContainerHighest : Theme.surfaceContainer)

                    RowLayout {
                        id: netRow
                        anchors.centerIn: parent
                        spacing: 4

                        Text {
                            text: Network.icon()
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            color: (bar.shellRoot && bar.shellRoot.networkOpen)
                                ? Theme.fgPrimaryContainer
                                : (Network.connected ? Theme.secondary : Theme.fgMuted)
                        }
                        Text {
                            text: Network.connected
                                ? (Network.connectionType === "ethernet" ? "ETH" : (Network.signalStrength + "%"))
                                : "Off"
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeXs
                            font.weight: Font.Medium
                            color: (bar.shellRoot && bar.shellRoot.networkOpen) ? Theme.fgPrimaryContainer : Theme.fg
                        }
                    }

                    MouseArea {
                        id: netMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (bar.shellRoot)
                                bar.shellRoot.toggleNetworkPopup();
                        }
                    }
                }

                Rectangle {
                    visible: SystemState.hasBattery
                    Layout.preferredHeight: 24
                    Layout.preferredWidth: batRow.implicitWidth + 14
                    radius: 12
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
                            font.weight: Font.Medium
                            color: SystemState.lowBattery ? Theme.error : Theme.fg
                        }
                    }
                }
            }
        }
    }
}
