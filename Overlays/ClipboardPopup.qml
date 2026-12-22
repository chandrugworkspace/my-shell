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
    property string activeTab: "all"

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

    readonly property var sourceItems: win.activeTab === "starred" ? (Clipboard.starredItems || []) : (Clipboard.items || [])

    readonly property var filteredItems: {
        const q = win.query.trim().toLowerCase();
        const src = win.sourceItems;
        if (!q)
            return src;
        const out = [];
        for (let i = 0; i < src.length; i++) {
            const it = src[i];
            if ((it.text || "").toLowerCase().indexOf(q) >= 0 || (it.id && it.id.indexOf(q) >= 0))
                out.push(it);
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
        color: Qt.rgba(0, 0, 0, 0.58)
        MouseArea {
            anchors.fill: parent
            onClicked: win.close()
        }
    }

    Item {
        id: clipboardAssembly
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 28
        anchors.horizontalCenter: parent.horizontalCenter
        width: 500
        height: 500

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
            border.color: Theme.borderStrong

            Rectangle {
                anchors.fill: parent
                anchors.margins: 12
                anchors.topMargin: 30
                radius: Theme.radiusLg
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
                            font.letterSpacing: 1.5
                            color: Theme.primary
                            Layout.fillWidth: true
                        }

                        Rectangle {
                            visible: win.activeTab === "all" && Clipboard.available && Clipboard.items.length > 0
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
                                font.weight: Font.Medium
                                color: clearMouse.containsMouse ? Theme.fgErrorContainer : Theme.error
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
                        Layout.preferredHeight: 34
                        radius: Theme.radiusPill
                        color: Theme.surfaceContainerLow
                        border.width: 1
                        border.color: Theme.border

                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: 3
                            spacing: 4

                            Rectangle {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                radius: Theme.radiusPill
                                color: win.activeTab === "all" ? Theme.primaryContainer : "transparent"

                                Row {
                                    anchors.centerIn: parent
                                    spacing: 6
                                    Text {
                                        text: "󰅌  All"
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSizeXs
                                        font.weight: win.activeTab === "all" ? Font.Bold : Font.Medium
                                        color: win.activeTab === "all" ? Theme.fgPrimaryContainer : Theme.fgMuted
                                    }
                                    Text {
                                        text: Clipboard.items.length
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSizeXs
                                        font.weight: Font.Bold
                                        color: win.activeTab === "all" ? Theme.primary : Theme.fgMuted
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: win.activeTab = "all"
                                }
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                radius: Theme.radiusPill
                                color: win.activeTab === "starred" ? Theme.tertiaryContainer : "transparent"

                                Row {
                                    anchors.centerIn: parent
                                    spacing: 6
                                    Text {
                                        text: "󰓎  Starred"
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSizeXs
                                        font.weight: win.activeTab === "starred" ? Font.Bold : Font.Medium
                                        color: win.activeTab === "starred" ? Theme.fgTertiaryContainer : Theme.fgMuted
                                    }
                                    Text {
                                        text: Clipboard.starredItems.length
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSizeXs
                                        font.weight: Font.Bold
                                        color: win.activeTab === "starred" ? Theme.tertiary : Theme.fgMuted
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: win.activeTab = "starred"
                                }
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 36
                        radius: Theme.radiusPill
                        color: Theme.surfaceContainerLow
                        border.width: 1
                        border.color: searchInput.activeFocus ? Theme.primary : Theme.border

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12
                            anchors.rightMargin: 12
                            spacing: 8

                            Text {
                                text: "󰍉"
                                font.family: Theme.fontFamily
                                font.pixelSize: 13
                                color: Theme.fgMuted
                            }

                            TextInput {
                                id: searchInput
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                verticalAlignment: TextInput.AlignVCenter
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeXs
                                color: Theme.fg
                                clip: true
                                onTextChanged: win.query = text
                                Keys.onEscapePressed: win.close()

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    visible: !searchInput.text
                                    text: win.activeTab === "starred" ? "Search starred..." : "Search clipboard..."
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSizeXs
                                    color: Theme.fgMuted
                                }
                            }
                        }
                    }

                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true

                        Column {
                            anchors.centerIn: parent
                            spacing: 8
                            visible: win.activeTab === "all" && !Clipboard.available

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: "󰅌"
                                font.family: Theme.fontFamily
                                font.pixelSize: 32
                                color: Theme.fgMuted
                            }
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: "cliphist is not installed"
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeSm
                                font.weight: Font.Bold
                                color: Theme.fg
                            }
                            Rectangle {
                                anchors.horizontalCenter: parent.horizontalCenter
                                implicitWidth: cmdTxt.implicitWidth + 20
                                implicitHeight: 28
                                radius: Theme.radiusSm
                                color: Theme.surfaceContainerHigh
                                border.width: 1
                                border.color: Theme.border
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
                            visible: (win.activeTab === "starred" || Clipboard.available) && win.filteredItems.length === 0
                            text: win.query
                                ? "No matching clips"
                                : (win.activeTab === "starred" ? "Star clips to pin them here" : "Clipboard history is empty")
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeXs
                            color: Theme.fgMuted
                        }

                        ListView {
                            id: clipList
                            anchors.fill: parent
                            visible: (win.activeTab === "starred" || Clipboard.available) && win.filteredItems.length > 0
                            clip: true
                            spacing: 8
                            model: win.filteredItems

                            delegate: Rectangle {
                                id: clipRow
                                required property var modelData
                                readonly property bool starred: win.activeTab === "starred" || Clipboard.isStarred(modelData)

                                width: clipList.width
                                implicitHeight: clipRow.modelData.isImage ? 92 : 66
                                radius: Theme.radiusMd
                                color: rowMouse.containsMouse ? Theme.surfaceContainerHigh : Theme.surfaceContainerLow
                                border.width: 1
                                border.color: rowMouse.containsMouse
                                    ? (win.activeTab === "starred" ? Theme.tertiary : Theme.primary)
                                    : Theme.border

                                Component.onCompleted: {
                                    if (clipRow.modelData.isImage)
                                        Clipboard.ensurePreview(clipRow.modelData);
                                }

                                ColumnLayout {
                                    anchors.fill: parent
                                    anchors.margins: 10
                                    spacing: 4

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 6

                                        Text {
                                            text: clipRow.modelData.id ? ("#" + clipRow.modelData.id) : "#clip"
                                            font.family: Theme.fontFamily
                                            font.pixelSize: Theme.fontSizeXs
                                            font.weight: Font.Bold
                                            color: win.activeTab === "starred" ? Theme.tertiary : Theme.primary
                                        }

                                        Rectangle {
                                            visible: clipRow.modelData.isImage
                                            implicitWidth: 36
                                            implicitHeight: 16
                                            radius: Theme.radiusPill
                                            color: Theme.tertiaryContainer
                                            Text {
                                                anchors.centerIn: parent
                                                text: "IMG"
                                                font.family: Theme.fontFamily
                                                font.pixelSize: 9
                                                font.weight: Font.Bold
                                                color: Theme.fgTertiaryContainer
                                            }
                                        }

                                        Item { Layout.fillWidth: true }

                                        Rectangle {
                                            visible: win.activeTab === "all"
                                            width: 24
                                            height: 24
                                            radius: 12
                                            color: delMouse.containsMouse ? Theme.errorContainer : "transparent"
                                            Text {
                                                anchors.centerIn: parent
                                                text: "󰆴"
                                                font.family: Theme.fontFamily
                                                font.pixelSize: 12
                                                color: delMouse.containsMouse ? Theme.fgErrorContainer : Theme.fgMuted
                                            }
                                            MouseArea {
                                                id: delMouse
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: Clipboard.remove(clipRow.modelData.raw)
                                            }
                                        }

                                        Rectangle {
                                            width: 24
                                            height: 24
                                            radius: 12
                                            color: clipRow.starred
                                                ? Theme.primary
                                                : (starMouse.containsMouse ? Theme.surfaceContainerHighest : "transparent")
                                            Text {
                                                anchors.centerIn: parent
                                                text: clipRow.starred ? "󰓎" : "󰓒"
                                                font.family: Theme.fontFamily
                                                font.pixelSize: 12
                                                color: clipRow.starred ? Theme.fgPrimary : Theme.fgMuted
                                            }
                                            MouseArea {
                                                id: starMouse
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: {
                                                    if (win.activeTab === "starred")
                                                        Clipboard.unstar(clipRow.modelData);
                                                    else
                                                        Clipboard.toggleStar(clipRow.modelData);
                                                }
                                            }
                                        }
                                    }

                                    RowLayout {
                                        Layout.fillWidth: true
                                        Layout.fillHeight: true
                                        spacing: 8

                                        Image {
                                            visible: clipRow.modelData.isImage && clipRow.modelData.previewPath !== ""
                                            Layout.preferredWidth: 84
                                            Layout.fillHeight: true
                                            fillMode: Image.PreserveAspectCrop
                                            asynchronous: true
                                            source: (clipRow.modelData.isImage && clipRow.modelData.previewPath) ? ("file://" + clipRow.modelData.previewPath) : ""
                                        }

                                        Text {
                                            Layout.fillWidth: true
                                            text: clipRow.modelData.text
                                            maximumLineCount: 2
                                            wrapMode: Text.WrapAnywhere
                                            elide: Text.ElideRight
                                            font.family: Theme.fontFamily
                                            font.pixelSize: Theme.fontSizeXs
                                            color: Theme.fg
                                        }
                                    }
                                }

                                MouseArea {
                                    id: rowMouse
                                    anchors.fill: parent
                                    anchors.topMargin: 28
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        if (win.activeTab === "starred")
                                            Clipboard.copyStarred(clipRow.modelData);
                                        else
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
            width: 164
            height: 36
            radius: Theme.radiusMd
            gradient: Gradient {
                GradientStop { position: 0.0; color: Theme.secondary }
                GradientStop { position: 0.5; color: Theme.primary }
                GradientStop { position: 1.0; color: Qt.darker(Theme.primary, 1.35) }
            }
            border.width: 1
            border.color: Theme.outline

            Rectangle {
                anchors.centerIn: parent
                anchors.verticalCenterOffset: 8
                width: 100
                height: 4
                radius: 2
                color: Qt.rgba(Theme.surfaceContainerLowest.r, Theme.surfaceContainerLowest.g, Theme.surfaceContainerLowest.b, 0.55)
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
