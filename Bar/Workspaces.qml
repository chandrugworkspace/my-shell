import QtQuick
import QtQuick.Layouts
import Quickshell.Hyprland
import ".."

RowLayout {
    id: root
    spacing: 4

    readonly property int activeId: Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : 1

    function hasWorkspace(wsId) {
        const list = Hyprland.workspaces ? Hyprland.workspaces.values : [];
        for (let i = 0; i < list.length; i++) {
            if (list[i].id === wsId)
                return true;
        }
        return false;
    }

    Repeater {
        model: [1, 2, 3, 4, 5, 6]

        Rectangle {
            id: pill
            required property int modelData
            readonly property bool isActive: root.activeId === modelData
            readonly property bool isOccupied: root.hasWorkspace(modelData)

            Layout.preferredWidth: isActive ? 26 : 18
            Layout.preferredHeight: 20
            radius: Theme.radiusPill
            color: isActive
                ? Theme.primary
                : (hoverArea.containsMouse
                    ? Theme.surfaceContainerHighest
                    : (isOccupied ? Theme.surfaceContainerHigh : "transparent"))
            border.width: isActive ? 0 : (isOccupied ? 1 : 0)
            border.color: Theme.border

            Behavior on Layout.preferredWidth {
                NumberAnimation { duration: 150; easing.type: Easing.OutCubic }
            }
            Behavior on color {
                ColorAnimation { duration: 120 }
            }

            Text {
                anchors.centerIn: parent
                text: pill.modelData
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeXs
                font.weight: pill.isActive ? Font.Bold : Font.Medium
                color: pill.isActive
                    ? Theme.onPrimary
                    : (pill.isOccupied ? Theme.onSurface : Theme.onSurfaceVariant)
            }

            MouseArea {
                id: hoverArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: Hyprland.dispatch("workspace " + pill.modelData)
            }
        }
    }
}
