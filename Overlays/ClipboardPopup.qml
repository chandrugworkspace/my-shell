import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import ".."
import "../Services"

PanelWindow {
    id: win

    property var shellRoot: null
    property string query: ""

    visible: win.shellRoot ? win.shellRoot.clipboardOpen : false

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "my-shell-clipboard"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    exclusionMode: ExclusionMode.Ignore

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"

    readonly property var filteredItems: {
        const q = win.query.trim().toLowerCase();
        const src = Clipboard.items || [];
        if (!q)
            return src;
        const out = [];
        for (let i = 0; i < src.length; i++) {
            if (src[i].text.toLowerCase().indexOf(q) >= 0)
                out.push(src[i]);
        }
        return out;
    }

    function close() {
        if (win.shellRoot)
            win.shellRoot.clipboardOpen = false;
    }

    onVisibleChanged: {
        if (win.visible) {
            win.query = "";
            searchInput.text = "";
            Clipboard.refresh();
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

    Item {
        id: clipboardAssembly
        anchors.centerIn: parent
        width: 460
        height: 580

        MouseArea { anchors.fill: parent }

        Rectangle {
            id: backingBoard
            anchors.top: parent.top
            anchors.topMargin: 22
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            radius: Theme.radiusXl
            color: Theme.surfaceContainerHigh
            border.width: 2
            border.color: Theme.outlineVariant

            Rectangle {
                anchors.fill: parent
                anchors.margins: 12
                anchors.topMargin: 28
                radius: Theme.radiusMd
                color: Theme.surfaceContainerLowest
                border.width: 1
                border.color: Theme.border

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 10

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        Text {
                            text: "CLIPBOARD"
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeMd
                            font.weight: Font.Bold
                            font.letterSpacing: 1.4
                            color: Theme.primary
                            Layout.fillWidth: true
                        }

                        Rectangle {
                            visible: Clipboard.available && Clipboard.items.length > 0
                            implicitWidth: clearTxt.implicitWidth + 16
                            implicitHeight: 24
                            radius: Theme.radiusPill
                            color: clearMouse.containsMouse ? Theme.errorContainer : Theme.surfaceContainer
                            border.width: 1
                            border.color: Theme.border

                            Text {
                                id: clearTxt
                                anchors.centerIn: parent
                                text: "Clear All"
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeXs
                                color: clearMouse.containsMouse ? Theme.onErrorContainer : Theme.error
                            }

                            MouseArea {
                                id: clearMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: Clipboard.wipe()
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        height: 1
                        color: Theme.border
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 34
                        radius: Theme.radiusMd
                        color: Theme.surfaceContainerLow
                        border.width: 1
                        border.color: searchInput.activeFocus ? Theme.primary : Theme.border

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10
                            spacing: 6

                            Text {
                                text: "󰍉"
                                font.family: Theme.fontFamily
                                font.pixelSize: 13
                                color: Theme.onSurfaceVariant
                            }

                            TextInput {
                                id: searchInput
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                verticalAlignment: TextInput.AlignVCenter
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeXs
                                color: Theme.onSurface
                                clip: true
                                onTextChanged: win.query = text
                                Keys.onEscapePressed: win.close()
                            }
                        }
                    }

                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true

                        Column {
                            anchors.centerIn: parent
                            spacing: 8
                            visible: !Clipboard.available

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: "󰅌"
                                font.family: Theme.fontFamily
                                font.pixelSize: 32
                                color: Theme.onSurfaceVariant
                            }
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: "cliphist is not installed"
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeSm
                                font.weight: Font.Bold
                                color: Theme.onSurface
                            }
                            Rectangle {
                                anchors.horizontalCenter: parent.horizontalCenter
                                implicitWidth: cmdTxt.implicitWidth + 20
                                implicitHeight: 28
                                radius: Theme.radiusSm
                                color: Theme.surfaceContainerHigh
                                Text {
                                    id: cmdTxt
                                    anchors.centerIn: parent
                                    text: "sudo pacman -S cliphist"
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSizeXs
                                    color: Theme.primary
                                }
                            }
                        }

                        Text {
                            anchors.centerIn: parent
                            visible: Clipboard.available && win.filteredItems.length === 0
                            text: win.query ? "No matching clips" : "Clipboard history is empty"
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeXs
                            color: Theme.onSurfaceVariant
                        }

                        ListView {
                            id: clipList
                            anchors.fill: parent
                            visible: Clipboard.available && win.filteredItems.length > 0
                            clip: true
                            spacing: 6
                            model: win.filteredItems

                            delegate: Rectangle {
                                id: clipRow
                                required property var modelData
                                width: clipList.width
                                height: 48
                                radius: Theme.radiusSm
                                color: rowMouse.containsMouse ? Theme.surfaceContainerHigh : Theme.surfaceContainerLow
                                border.width: 1
                                border.color: rowMouse.containsMouse ? Theme.primary : Theme.border

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 10
                                    anchors.rightMargin: 8
                                    spacing: 8

                                    Rectangle {
                                        visible: clipRow.modelData.isImage
                                        implicitWidth: 36
                                        implicitHeight: 20
                                        radius: Theme.radiusPill
                                        color: Theme.tertiaryContainer
                                        Text {
                                            anchors.centerIn: parent
                                            text: "IMG"
                                            font.family: Theme.fontFamily
                                            font.pixelSize: 9
                                            font.weight: Font.Bold
                                            color: Theme.onTertiaryContainer
                                        }
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: clipRow.modelData.text
                                        maximumLineCount: 2
                                        wrapMode: Text.WrapAnywhere
                                        elide: Text.ElideRight
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSizeXs
                                        color: Theme.onSurface
                                    }

                                    Rectangle {
                                        Layout.preferredWidth: 24
                                        Layout.preferredHeight: 24
                                        radius: Theme.radiusSm
                                        color: delMouse.containsMouse ? Theme.errorContainer : "transparent"
                                        z: 2

                                        Text {
                                            anchors.centerIn: parent
                                            text: "󰆴"
                                            font.family: Theme.fontFamily
                                            font.pixelSize: 12
                                            color: delMouse.containsMouse ? Theme.onErrorContainer : Theme.onSurfaceVariant
                                        }

                                        MouseArea {
                                            id: delMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: Clipboard.remove(clipRow.modelData.raw)
                                        }
                                    }
                                }

                                MouseArea {
                                    id: rowMouse
                                    anchors.fill: parent
                                    anchors.rightMargin: 34
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        Clipboard.copy(clipRow.modelData.raw);
                                        win.close();
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        Rectangle {
            id: clipSpring
            anchors.top: parent.top
            anchors.topMargin: 12
            anchors.horizontalCenter: parent.horizontalCenter
            width: 156
            height: 36
            radius: Theme.radiusMd
            gradient: Gradient {
                GradientStop { position: 0.0; color: Theme.secondary }
                GradientStop { position: 0.5; color: Theme.primary }
                GradientStop { position: 1.0; color: Qt.darker(Theme.primary, 1.3) }
            }
            border.width: 1
            border.color: Theme.outline

            Rectangle {
                anchors.centerIn: parent
                anchors.verticalCenterOffset: 8
                width: 96
                height: 4
                radius: 2
                color: Qt.rgba(Theme.surfaceContainerLowest.r, Theme.surfaceContainerLowest.g, Theme.surfaceContainerLowest.b, 0.35)
            }
        }

        Rectangle {
            id: clipLoop
            anchors.top: parent.top
            anchors.horizontalCenter: parent.horizontalCenter
            width: 58
            height: 22
            radius: 11
            color: Theme.surfaceContainerLowest
            border.width: 4
            border.color: Theme.primary
        }
    }
}
