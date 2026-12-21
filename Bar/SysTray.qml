import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import ".."

RowLayout {
    id: root
    property var hostWindow: null
    spacing: 4

    Repeater {
        model: SystemTray.items

        Rectangle {
            id: trayItem
            required property SystemTrayItem modelData

            Layout.preferredWidth: 22
            Layout.preferredHeight: 22
            radius: Theme.radiusSm
            color: trayMouse.containsMouse ? Theme.surfaceContainerHigh : "transparent"

            IconImage {
                anchors.centerIn: parent
                width: 15
                height: 15
                source: trayItem.modelData.icon
                smooth: true
            }

            MouseArea {
                id: trayMouse
                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                cursorShape: Qt.PointingHandCursor
                onClicked: mouse => {
                    if (mouse.button === Qt.RightButton && trayItem.modelData.hasMenu) {
                        const pos = trayItem.mapToItem(null, 0, trayItem.height);
                        trayItem.modelData.display(root.hostWindow, pos.x, pos.y);
                    } else {
                        trayItem.modelData.activate();
                    }
                }
            }
        }
    }
}
