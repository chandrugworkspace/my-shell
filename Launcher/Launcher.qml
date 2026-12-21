import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import ".."

PanelWindow {
    id: win

    property var shellRoot: null
    property string query: ""
    property int selectedIndex: 0

    visible: win.shellRoot ? win.shellRoot.launcherOpen : false

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "my-shell-launcher"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    exclusionMode: ExclusionMode.Ignore

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"

    readonly property var results: {
        const q = win.query.trim().toLowerCase();
        const apps = DesktopEntries.applications ? DesktopEntries.applications.values : [];
        const scored = [];
        for (let i = 0; i < apps.length; i++) {
            const app = apps[i];
            if (!app || app.noDisplay)
                continue;
            const name = (app.name || "").toLowerCase();
            const generic = (app.genericName || "").toLowerCase();
            const comment = (app.comment || "").toLowerCase();
            let score = 0;
            if (!q) {
                score = 1;
            } else if (name.indexOf(q) === 0) {
                score = 100;
            } else if (name.indexOf(q) > 0) {
                score = 60;
            } else if (generic.indexOf(q) >= 0) {
                score = 40;
            } else if (comment.indexOf(q) >= 0) {
                score = 20;
            } else {
                continue;
            }
            scored.push({ app: app, score: score });
        }
        scored.sort((a, b) => {
            if (b.score !== a.score)
                return b.score - a.score;
            return (a.app.name || "").localeCompare(b.app.name || "");
        });
        const out = [];
        for (let i = 0; i < Math.min(40, scored.length); i++)
            out.push(scored[i].app);
        return out;
    }

    function close() {
        if (win.shellRoot)
            win.shellRoot.launcherOpen = false;
    }

    function launchSelected() {
        if (win.results.length === 0)
            return;
        const idx = Math.max(0, Math.min(win.results.length - 1, win.selectedIndex));
        win.results[idx].execute();
        win.close();
    }

    onVisibleChanged: {
        if (win.visible) {
            win.query = "";
            win.selectedIndex = 0;
            searchInput.text = "";
            searchInput.forceActiveFocus();
        }
    }

    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.42)
        MouseArea {
            anchors.fill: parent
            onClicked: win.close()
        }
    }

    Rectangle {
        anchors.centerIn: parent
        width: 560
        height: 460
        radius: Theme.radiusXl
        color: Qt.rgba(Theme.surfaceContainerLowest.r, Theme.surfaceContainerLowest.g, Theme.surfaceContainerLowest.b, 0.95)
        border.width: 1
        border.color: Theme.borderStrong
        clip: true

        MouseArea { anchors.fill: parent }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 16
            spacing: 12

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 42
                radius: Theme.radiusPill
                color: Theme.surfaceContainerLow
                border.width: 1
                border.color: searchInput.activeFocus ? Theme.primary : Theme.border

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 16
                    anchors.rightMargin: 16
                    spacing: 10

                    Text {
                        text: "󰍉"
                        font.family: Theme.fontFamily
                        font.pixelSize: 16
                        color: Theme.primary
                    }

                    TextInput {
                        id: searchInput
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        verticalAlignment: TextInput.AlignVCenter
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeMd
                        color: Theme.onSurface
                        clip: true
                        onTextChanged: {
                            win.query = text;
                            win.selectedIndex = 0;
                        }
                        Keys.onEscapePressed: win.close()
                        Keys.onReturnPressed: win.launchSelected()
                        Keys.onEnterPressed: win.launchSelected()
                        Keys.onDownPressed: {
                            if (win.results.length > 0) {
                                win.selectedIndex = (win.selectedIndex + 1) % win.results.length;
                                appList.positionViewAtIndex(win.selectedIndex, ListView.Contain);
                            }
                        }
                        Keys.onUpPressed: {
                            if (win.results.length > 0) {
                                win.selectedIndex = (win.selectedIndex - 1 + win.results.length) % win.results.length;
                                appList.positionViewAtIndex(win.selectedIndex, ListView.Contain);
                            }
                        }
                    }
                }
            }

            ListView {
                id: appList
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: 4
                model: win.results

                delegate: Rectangle {
                    id: appRow
                    required property var modelData
                    required property int index
                    readonly property bool selected: win.selectedIndex === index

                    width: appList.width
                    height: 46
                    radius: Theme.radiusMd
                    color: selected
                        ? Theme.primaryContainer
                        : (rowMouse.containsMouse ? Theme.surfaceContainerHigh : "transparent")

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        spacing: 12

                        IconImage {
                            width: 24
                            height: 24
                            source: Quickshell.iconPath(appRow.modelData.icon || "application-x-executable", true)
                            smooth: true
                        }

                        Column {
                            Layout.fillWidth: true
                            Text {
                                text: appRow.modelData.name || ""
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeSm
                                font.weight: appRow.selected ? Font.Bold : Font.Medium
                                color: appRow.selected ? Theme.onPrimaryContainer : Theme.onSurface
                                elide: Text.ElideRight
                                width: parent.width
                            }
                            Text {
                                visible: !!(appRow.modelData.genericName || appRow.modelData.comment)
                                text: appRow.modelData.genericName || appRow.modelData.comment || ""
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeXs
                                color: appRow.selected ? Theme.onPrimaryContainer : Theme.onSurfaceVariant
                                opacity: 0.8
                                elide: Text.ElideRight
                                width: parent.width
                            }
                        }
                    }

                    MouseArea {
                        id: rowMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: win.selectedIndex = appRow.index
                        onClicked: {
                            appRow.modelData.execute();
                            win.close();
                        }
                    }
                }
            }
        }
    }
}
