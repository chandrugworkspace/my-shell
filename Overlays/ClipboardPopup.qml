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
            if (src[i].text.toLowerCase().indexOf(q) >= 0 || (src[i].id && src[i].id.indexOf(q) >= 0))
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
        color: Qt.rgba(0, 0, 0, 0.45)
        MouseArea {
            anchors.fill: parent
            onClicked: win.close()
        }
    }

    RowLayout {
        id: dualPanel
        anchors.centerIn: parent
        width: Math.min(920, parent.width - 48)
        height: Math.min(580, parent.height - 80)
        spacing: 14

        Rectangle {
            id: leftCard
            Layout.fillWidth: true
            Layout.preferredWidth: 500
            Layout.fillHeight: true
            radius: Theme.radiusXl
            color: Qt.rgba(Theme.surfaceContainerLowest.r, Theme.surfaceContainerLowest.g, Theme.surfaceContainerLowest.b, 0.96)
            border.width: 1
            border.color: Theme.borderStrong
            clip: true

            MouseArea { anchors.fill: parent }

            Rectangle {
                anchors.top: parent.top
                anchors.horizontalCenter: parent.horizontalCenter
                width: 96
                height: 6
                radius: 3
                color: Theme.primary
                opacity: 0.9
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 16
                anchors.topMargin: 18
                spacing: 10

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Text {
                        text: "󰅌"
                        font.family: Theme.fontFamily
                        font.pixelSize: 16
                        color: Theme.primary
                    }
                    Text {
                        text: "Clipboard"
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeLg
                        font.weight: Font.Bold
                        color: Theme.fg
                    }
                    Rectangle {
                        implicitWidth: Math.max(28, clipCountTxt.implicitWidth + 14)
                        implicitHeight: 22
                        radius: Theme.radiusPill
                        color: Theme.surfaceContainerHigh
                        Text {
                            id: clipCountTxt
                            anchors.centerIn: parent
                            text: win.filteredItems.length
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeXs
                            font.weight: Font.Bold
                            color: Theme.primary
                        }
                    }

                    Item { Layout.fillWidth: true }

                    Rectangle {
                        visible: Clipboard.available && Clipboard.items.length > 0
                        implicitWidth: clearTxt.implicitWidth + 16
                        implicitHeight: 24
                        radius: Theme.radiusPill
                        color: clearMouse.containsMouse ? Theme.errorContainer : Theme.surfaceContainerHigh
                        Text {
                            id: clearTxt
                            anchors.centerIn: parent
                            text: "Clear All"
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeXs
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
                    Layout.preferredHeight: 36
                    radius: Theme.radiusPill
                    color: Theme.surfaceContainerLow
                    border.width: 1
                    border.color: searchInput.activeFocus ? Theme.primary : Theme.border

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 14
                        anchors.rightMargin: 14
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
                                text: "Search clipboard..."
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
                        visible: !Clipboard.available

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
                        color: Theme.fgMuted
                    }

                    ListView {
                        id: clipList
                        anchors.fill: parent
                        visible: Clipboard.available && win.filteredItems.length > 0
                        clip: true
                        spacing: 8
                        model: win.filteredItems

                        delegate: Rectangle {
                            id: clipRow
                            required property var modelData
                            readonly property bool starred: Clipboard.isStarred(modelData)

                            width: clipList.width
                            implicitHeight: clipRow.modelData.isImage ? 92 : 66
                            radius: Theme.radiusMd
                            color: rowMouse.containsMouse ? Theme.surfaceContainerHigh : Theme.surfaceContainerLow
                            border.width: 1
                            border.color: rowMouse.containsMouse ? Theme.primary : Theme.border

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
                                        color: Theme.primary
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
                                            onClicked: Clipboard.toggleStar(clipRow.modelData)
                                        }
                                    }
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    spacing: 8

                                    Image {
                                        visible: clipRow.modelData.isImage && clipRow.modelData.previewPath !== ""
                                        Layout.preferredWidth: 88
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
                                    Clipboard.copy(clipRow.modelData.raw);
                                    win.close();
                                }
                            }
                        }
                    }
                }
            }
        }

        Rectangle {
            id: rightCard
            Layout.preferredWidth: 340
            Layout.fillHeight: true
            radius: Theme.radiusXl
            color: Qt.rgba(Theme.surfaceContainerLowest.r, Theme.surfaceContainerLowest.g, Theme.surfaceContainerLowest.b, 0.96)
            border.width: 1
            border.color: Theme.borderStrong
            clip: true

            MouseArea { anchors.fill: parent }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 16
                anchors.topMargin: 18
                spacing: 10

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Text {
                        text: "󰓎"
                        font.family: Theme.fontFamily
                        font.pixelSize: 16
                        color: Theme.tertiary
                    }
                    Text {
                        text: "Starred"
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeLg
                        font.weight: Font.Bold
                        color: Theme.fg
                    }
                    Rectangle {
                        implicitWidth: Math.max(28, starCountTxt.implicitWidth + 14)
                        implicitHeight: 22
                        radius: Theme.radiusPill
                        color: Theme.surfaceContainerHigh
                        Text {
                            id: starCountTxt
                            anchors.centerIn: parent
                            text: Clipboard.starredItems.length
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeXs
                            font.weight: Font.Bold
                            color: Theme.tertiary
                        }
                    }
                    Item { Layout.fillWidth: true }
                }

                Rectangle {
                    Layout.fillWidth: true
                    height: 1
                    color: Theme.border
                }

                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    Text {
                        anchors.centerIn: parent
                        visible: Clipboard.starredItems.length === 0
                        text: "Star clips to pin them here"
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeXs
                        color: Theme.fgMuted
                    }

                    ListView {
                        id: starredList
                        anchors.fill: parent
                        visible: Clipboard.starredItems.length > 0
                        clip: true
                        spacing: 8
                        model: Clipboard.starredItems

                        delegate: Rectangle {
                            id: starRow
                            required property var modelData
                            width: starredList.width
                            implicitHeight: starRow.modelData.isImage ? 88 : 64
                            radius: Theme.radiusMd
                            color: srMouse.containsMouse ? Theme.surfaceContainerHigh : Theme.surfaceContainerLow
                            border.width: 1
                            border.color: srMouse.containsMouse ? Theme.tertiary : Theme.border

                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: 10
                                spacing: 4

                                RowLayout {
                                    Layout.fillWidth: true
                                    Text {
                                        text: starRow.modelData.id ? ("#" + starRow.modelData.id) : "#pin"
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSizeXs
                                        font.weight: Font.Bold
                                        color: Theme.tertiary
                                        Layout.fillWidth: true
                                    }

                                    Rectangle {
                                        width: 24
                                        height: 24
                                        radius: 12
                                        color: Theme.primary
                                        Text {
                                            anchors.centerIn: parent
                                            text: "󰓎"
                                            font.family: Theme.fontFamily
                                            font.pixelSize: 12
                                            color: Theme.fgPrimary
                                        }
                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: Clipboard.unstar(starRow.modelData)
                                        }
                                    }
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    spacing: 8

                                    Image {
                                        visible: starRow.modelData.isImage && starRow.modelData.previewPath !== ""
                                        Layout.preferredWidth: 72
                                        Layout.fillHeight: true
                                        fillMode: Image.PreserveAspectCrop
                                        asynchronous: true
                                        source: (starRow.modelData.isImage && starRow.modelData.previewPath) ? ("file://" + starRow.modelData.previewPath) : ""
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: starRow.modelData.text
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
                                id: srMouse
                                anchors.fill: parent
                                anchors.topMargin: 28
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    Clipboard.copyStarred(starRow.modelData);
                                    win.close();
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
