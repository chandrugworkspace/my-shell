import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Hyprland
import ".."

RowLayout {
    id: root
    spacing: 5

    readonly property int activeId: Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : 1
    readonly property string iconPath: "file://" + Quickshell.env("HOME") + "/.config/quickshell/my-shell/assets/ironman-ws.png"

    readonly property var activeWorkspaces: {
        const list = Hyprland.workspaces ? Hyprland.workspaces.values : [];
        const ids = [];
        for (let i = 0; i < list.length; i++) {
            const ws = list[i];
            if (ws && ws.id > 0)
                ids.push(ws.id);
        }
        if (ids.indexOf(root.activeId) < 0 && root.activeId > 0)
            ids.push(root.activeId);
        ids.sort((a, b) => a - b);
        return ids;
    }

    function switchTo(wsId) {
        if (wsId > 0)
            Hyprland.dispatch("workspace " + wsId);
    }

    Repeater {
        model: root.activeWorkspaces

        Rectangle {
            id: pill
            required property int modelData
            readonly property bool isActive: root.activeId === modelData

            Layout.preferredWidth: isActive ? 28 : 22
            Layout.preferredHeight: 24
            radius: Theme.radiusPill
            color: isActive
                ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.24)
                : (hoverArea.containsMouse ? Theme.surfaceContainerHighest : "transparent")
            border.width: isActive ? 1 : 0
            border.color: Theme.primary

            Behavior on Layout.preferredWidth {
                NumberAnimation { duration: 150; easing.type: Easing.OutCubic }
            }

            Image {
                id: maskImg
                anchors.centerIn: parent
                width: pill.isActive ? 15 : 13
                height: pill.isActive ? 18 : 15
                fillMode: Image.PreserveAspectFit
                smooth: true
                source: root.iconPath
                visible: false
            }

            MultiEffect {
                anchors.fill: maskImg
                source: maskImg
                colorization: 1.0
                colorizationColor: pill.isActive ? Theme.primary : Theme.secondary
                opacity: pill.isActive ? 1.0 : 0.8
            }

            MouseArea {
                id: hoverArea
                anchors.fill: parent
                z: 10
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton
                preventStealing: true
                cursorShape: Qt.PointingHandCursor
                onClicked: mouse => {
                    mouse.accepted = true;
                    root.switchTo(pill.modelData);
                }
                onWheel: wheel => {
                    if (wheel.angleDelta.y > 0)
                        root.switchTo(Math.max(1, root.activeId - 1));
                    else if (wheel.angleDelta.y < 0)
                        root.switchTo(root.activeId + 1);
                }
            }
        }
    }
}
