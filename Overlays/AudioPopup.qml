import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import ".."
import "../Services"

PanelWindow {
    id: win

    property var shellRoot: null

    visible: win.shellRoot ? win.shellRoot.audioOpen : false

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "my-shell-audio"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    exclusionMode: ExclusionMode.Ignore

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"

    function close() {
        if (win.shellRoot)
            win.shellRoot.audioOpen = false;
    }

    onVisibleChanged: {
        if (win.visible)
            keyCatch.forceActiveFocus();
    }

    Item {
        id: keyCatch
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: win.close()
    }

    MouseArea {
        anchors.fill: parent
        onClicked: win.close()
    }

    Rectangle {
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.topMargin: 50
        anchors.rightMargin: 10
        width: 340
        height: popCol.implicitHeight + 28
        radius: Theme.radiusXl
        color: Qt.rgba(Theme.surfaceContainerLowest.r, Theme.surfaceContainerLowest.g, Theme.surfaceContainerLowest.b, 0.96)
        border.width: 1
        border.color: Theme.borderStrong

        MouseArea { anchors.fill: parent }

        ColumnLayout {
            id: popCol
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: 14
            spacing: 10

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Text {
                    text: Audio.icon() + "  Audio Output"
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeMd
                    font.weight: Font.Bold
                    color: Theme.primary
                    Layout.fillWidth: true
                }

                Rectangle {
                    implicitWidth: muteLbl.implicitWidth + 16
                    implicitHeight: 24
                    radius: Theme.radiusPill
                    color: Audio.muted ? Theme.errorContainer : Theme.surfaceContainerHigh
                    border.width: 1
                    border.color: Audio.muted ? Theme.error : Theme.border

                    Text {
                        id: muteLbl
                        anchors.centerIn: parent
                        text: Audio.muted ? "Muted" : "Mute"
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeXs
                        color: Audio.muted ? Theme.fgErrorContainer : Theme.fg
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Audio.toggleMute()
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Rectangle {
                    implicitWidth: 26
                    implicitHeight: 26
                    radius: 13
                    color: Theme.surfaceContainerHigh
                    Text {
                        anchors.centerIn: parent
                        text: "-"
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeMd
                        color: Theme.fg
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Audio.adjustVolume(-5)
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 10
                    radius: 5
                    color: Theme.surfaceContainerHighest

                    Rectangle {
                        width: parent.width * Math.min(1, Audio.volumePercent / 100)
                        height: parent.height
                        radius: 5
                        color: Audio.muted ? Theme.error : Theme.primary
                        Behavior on width { NumberAnimation { duration: 90 } }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: mouse => Audio.setVolume((mouse.x / width) * 100)
                        onPositionChanged: mouse => {
                            if (pressed)
                                Audio.setVolume((mouse.x / width) * 100);
                        }
                    }
                }

                Rectangle {
                    implicitWidth: 26
                    implicitHeight: 26
                    radius: 13
                    color: Theme.surfaceContainerHigh
                    Text {
                        anchors.centerIn: parent
                        text: "+"
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeMd
                        color: Theme.fg
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Audio.adjustVolume(5)
                    }
                }

                Text {
                    Layout.preferredWidth: 36
                    horizontalAlignment: Text.AlignRight
                    text: Audio.volumePercent + "%"
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeXs
                    font.weight: Font.Bold
                    color: Audio.muted ? Theme.error : Theme.fg
                }
            }

            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: Theme.border
            }

            Text {
                text: "Output Devices"
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeXs
                color: Theme.fgMuted
            }

            Repeater {
                model: Audio.outputSinks

                Rectangle {
                    id: sinkRow
                    required property var modelData
                    readonly property bool isCurrent: Audio.sink && modelData.id === Audio.sink.id

                    Layout.fillWidth: true
                    Layout.preferredHeight: 38
                    radius: Theme.radiusMd
                    color: isCurrent
                        ? Theme.primaryContainer
                        : (sinkMouse.containsMouse ? Theme.surfaceContainerHighest : Theme.surfaceContainerLow)
                    border.width: 1
                    border.color: isCurrent ? Theme.primary : Theme.border

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        spacing: 8

                        Text {
                            text: sinkRow.isCurrent ? "󰄬" : "󰓃"
                            font.family: Theme.fontFamily
                            font.pixelSize: 13
                            color: sinkRow.isCurrent ? Theme.fgPrimaryContainer : Theme.fgMuted
                        }

                        Text {
                            text: sinkRow.modelData.nickname || sinkRow.modelData.description || sinkRow.modelData.name
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeXs
                            font.weight: sinkRow.isCurrent ? Font.Bold : Font.Medium
                            color: sinkRow.isCurrent ? Theme.fgPrimaryContainer : Theme.fg
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                        }
                    }

                    MouseArea {
                        id: sinkMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Audio.selectSink(sinkRow.modelData)
                    }
                }
            }

            Text {
                visible: Audio.outputSinks.length === 0
                text: "No PipeWire output devices detected"
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeXs
                color: Theme.fgMuted
                Layout.alignment: Qt.AlignHCenter
            }
        }
    }
}
