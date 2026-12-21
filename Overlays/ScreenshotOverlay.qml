import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import ".."

Item {
    id: root

    property bool flashing: false
    property bool toastVisible: false
    property string previewPath: ""

    function trigger(path) {
        root.previewPath = (path || "").trim();
        root.flashing = true;
        flashTimer.restart();
        root.toastVisible = true;
        toastTimer.restart();
    }

    Timer {
        id: flashTimer
        interval: 260
        onTriggered: root.flashing = false
    }

    Timer {
        id: toastTimer
        interval: 2600
        onTriggered: root.toastVisible = false
    }

    Process {
        id: openProc
    }

    PanelWindow {
        visible: root.flashing
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "my-shell-screenshot-flash"
        exclusionMode: ExclusionMode.Ignore
        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }
        color: "transparent"

        Rectangle {
            anchors.fill: parent
            color: Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, root.flashing ? 0.22 : 0)
            border.width: 4
            border.color: Theme.primary

            Behavior on color {
                ColorAnimation { duration: 240; easing.type: Easing.OutCubic }
            }
        }
    }

    PanelWindow {
        visible: root.toastVisible
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "my-shell-screenshot-toast"
        exclusionMode: ExclusionMode.Ignore
        anchors {
            bottom: true
            right: true
        }
        margins {
            bottom: 24
            right: 20
        }
        implicitWidth: 270
        implicitHeight: root.previewPath ? 168 : 66
        color: "transparent"

        Rectangle {
            anchors.fill: parent
            radius: Theme.radiusLg
            color: Qt.rgba(Theme.surfaceContainerLowest.r, Theme.surfaceContainerLowest.g, Theme.surfaceContainerLowest.b, 0.96)
            border.width: 1
            border.color: Theme.primary
            clip: true

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 10
                spacing: 8

                Image {
                    visible: root.previewPath !== ""
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    fillMode: Image.PreserveAspectCrop
                    source: root.previewPath ? ("file://" + root.previewPath) : ""
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Text {
                        text: "󰄀"
                        font.family: Theme.fontFamily
                        font.pixelSize: 15
                        color: Theme.primary
                    }
                    Text {
                        text: "Screenshot saved & copied"
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeXs
                        font.weight: Font.Bold
                        color: Theme.fg
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                    }
                }
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (root.previewPath) {
                        openProc.command = ["xdg-open", root.previewPath];
                        openProc.running = true;
                    }
                    root.toastVisible = false;
                }
            }
        }
    }
}
