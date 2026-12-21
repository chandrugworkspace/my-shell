import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import ".."
import "../Services"

PanelWindow {
    id: win

    property var shellRoot: null
    property string activeTab: "wallpaper"
    property var wallpaperFiles: []
    property var monitors: []
    property var soundFiles: []

    readonly property var categories: [
        { id: "general",    icon: "󰒓", label: "General" },
        { id: "appearance", icon: "󰏘", label: "Appearance" },
        { id: "wallpaper",  icon: "󰸉", label: "Wallpaper" },
        { id: "widgets",    icon: "󰕮", label: "Widgets" },
        { id: "audio",      icon: "󰕾", label: "Audio" },
        { id: "display",    icon: "󰍹", label: "Display" },
        { id: "keybinds",   icon: "󰌌", label: "Keybinds" },
        { id: "system",     icon: "󰍛", label: "System" }
    ]

    readonly property var schemeTypes: [
        "scheme-tonal-spot",
        "scheme-vibrant",
        "scheme-expressive",
        "scheme-content",
        "scheme-monochrome"
    ]

    readonly property var keybindList: [
        { keys: "SUPER + Space",    desc: "Open app launcher" },
        { keys: "SUPER + V",        desc: "Toggle clipboard history" },
        { keys: "SUPER + ,",        desc: "Toggle this Settings window" },
        { keys: "SUPER + M",        desc: "Toggle wave audio visualizer" },
        { keys: "SUPER + Escape",   desc: "Toggle quick settings" },
        { keys: "SUPER + L",        desc: "Lock screen (ryoku-shell lock)" },
        { keys: "3-Finger Swipe",   desc: "Switch workspaces horizontally" },
        { keys: "SUPER + 1..6",     desc: "Jump to workspace" },
        { keys: "SUPER + Q",        desc: "Close active window" },
        { keys: "SUPER + F",        desc: "Fullscreen active window" }
    ]

    visible: win.shellRoot ? win.shellRoot.settingsOpen : false

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "my-shell-settings"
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
            win.shellRoot.settingsOpen = false;
    }

    function scanWallpapers() {
        if (!wallScanProc.running)
            wallScanProc.running = true;
    }

    function scanMonitors() {
        if (!monProc.running)
            monProc.running = true;
    }

    function scanSounds() {
        if (!soundScanProc.running)
            soundScanProc.running = true;
    }

    onVisibleChanged: {
        if (win.visible) {
            win.scanWallpapers();
            win.scanMonitors();
            win.scanSounds();
            manualPathInput.text = Config.wallpaperPath;
            soundPathInput.text = Config.notificationSoundPath;
            keyFocus.forceActiveFocus();
        }
    }

    Process {
        id: wallScanProc
        command: [
            "sh", "-c",
            "find \"$HOME/Pictures/Wallpapers\" -maxdepth 2 -type f 2>/dev/null | grep -iE '\\.(png|jpg|jpeg|webp|avif|bmp|mp4|webm|mkv|gif)$' | sort"
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n");
                const list = [];
                for (let i = 0; i < lines.length; i++) {
                    const p = lines[i].trim();
                    if (!p)
                        continue;
                    const parts = p.split("/");
                    list.push({
                        path: p,
                        name: parts[parts.length - 1],
                        isVideo: Wallpaper.isVideo(p)
                    });
                }
                win.wallpaperFiles = list;
            }
        }
    }

    Process {
        id: soundScanProc
        command: [
            "sh", "-c",
            "find \"$HOME/Music\" /usr/share/sounds/freedesktop/stereo -maxdepth 2 -type f 2>/dev/null | grep -iE '\\.(wav|ogg|oga|mp3)$' | sort | head -n 16"
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n");
                const list = [];
                for (let i = 0; i < lines.length; i++) {
                    const p = lines[i].trim();
                    if (!p)
                        continue;
                    const parts = p.split("/");
                    list.push({ path: p, name: parts[parts.length - 1] });
                }
                win.soundFiles = list;
            }
        }
    }

    Process {
        id: monProc
        command: ["hyprctl", "monitors", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    win.monitors = JSON.parse(text);
                } catch (e) {
                    win.monitors = [];
                }
            }
        }
    }

    component TogglePill: Rectangle {
        id: tp
        property bool checked: false
        signal toggled()

        implicitWidth: 42
        implicitHeight: 22
        radius: Theme.radiusPill
        color: tp.checked ? Theme.primary : Theme.surfaceContainerHighest
        border.width: 1
        border.color: tp.checked ? Theme.primary : Theme.border

        Behavior on color { ColorAnimation { duration: 120 } }

        Rectangle {
            width: 16
            height: 16
            radius: 8
            y: 3
            x: tp.checked ? 23 : 3
            color: tp.checked ? Theme.onPrimary : Theme.onSurfaceVariant

            Behavior on x { NumberAnimation { duration: 130; easing.type: Easing.OutCubic } }
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: tp.toggled()
        }
    }

    component SectionCard: Rectangle {
        default property alias body: innerCol.data
        Layout.fillWidth: true
        implicitHeight: innerCol.implicitHeight + 24
        radius: Theme.radiusLg
        color: Theme.surfaceContainerLow
        border.width: 1
        border.color: Theme.border

        ColumnLayout {
            id: innerCol
            anchors.fill: parent
            anchors.margins: 12
            spacing: 10
        }
    }

    Item {
        id: keyFocus
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: win.close()
    }

    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.45)

        MouseArea {
            anchors.fill: parent
            onClicked: win.close()
        }
    }

    Rectangle {
        id: dialog
        anchors.centerIn: parent
        width: Math.min(920, parent.width - 48)
        height: Math.min(620, parent.height - 64)
        radius: Theme.radiusXl
        color: Qt.rgba(Theme.surfaceContainerLowest.r, Theme.surfaceContainerLowest.g, Theme.surfaceContainerLowest.b, 0.96)
        border.width: 1
        border.color: Theme.borderStrong
        clip: true

        MouseArea { anchors.fill: parent }

        RowLayout {
            anchors.fill: parent
            spacing: 0

            Rectangle {
                Layout.preferredWidth: 210
                Layout.fillHeight: true
                color: Theme.surfaceContainerLow

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 6

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.bottomMargin: 8
                        spacing: 8

                        Rectangle {
                            width: 28
                            height: 28
                            radius: Theme.radiusSm
                            color: Theme.primaryContainer
                            Text {
                                anchors.centerIn: parent
                                text: "󰒓"
                                font.family: Theme.fontFamily
                                font.pixelSize: 14
                                color: Theme.onPrimaryContainer
                            }
                        }
                        Column {
                            Text {
                                text: "my-shell"
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeMd
                                font.weight: Font.Bold
                                color: Theme.onSurface
                            }
                            Text {
                                text: "Settings"
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeXs
                                color: Theme.onSurfaceVariant
                            }
                        }
                    }

                    Repeater {
                        model: win.categories

                        Rectangle {
                            id: navItem
                            required property var modelData
                            readonly property bool active: win.activeTab === modelData.id

                            Layout.fillWidth: true
                            Layout.preferredHeight: 36
                            radius: Theme.radiusMd
                            color: active
                                ? Theme.primaryContainer
                                : (navMouse.containsMouse ? Theme.surfaceContainerHigh : "transparent")

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 12
                                anchors.rightMargin: 12
                                spacing: 10

                                Text {
                                    text: navItem.modelData.icon
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 14
                                    color: navItem.active ? Theme.onPrimaryContainer : Theme.onSurfaceVariant
                                }
                                Text {
                                    text: navItem.modelData.label
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSizeSm
                                    font.weight: navItem.active ? Font.Bold : Font.Medium
                                    color: navItem.active ? Theme.onPrimaryContainer : Theme.onSurface
                                    Layout.fillWidth: true
                                }
                            }

                            MouseArea {
                                id: navMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: win.activeTab = navItem.modelData.id
                            }
                        }
                    }

                    Item { Layout.fillHeight: true }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 34
                        radius: Theme.radiusPill
                        color: closeMouse.containsMouse ? Theme.surfaceContainerHighest : Theme.surfaceContainer

                        Text {
                            anchors.centerIn: parent
                            text: "Close (Esc)"
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeXs
                            color: Theme.onSurfaceVariant
                        }

                        MouseArea {
                            id: closeMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: win.close()
                        }
                    }
                }
            }

            Rectangle {
                Layout.preferredWidth: 1
                Layout.fillHeight: true
                color: Theme.border
            }

            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 22
                    spacing: 14

                    RowLayout {
                        Layout.fillWidth: true
                        Text {
                            text: {
                                for (let i = 0; i < win.categories.length; i++) {
                                    if (win.categories[i].id === win.activeTab)
                                        return win.categories[i].label;
                                }
                                return "";
                            }
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeXl
                            font.weight: Font.Bold
                            color: Theme.onSurface
                        }
                        Item { Layout.fillWidth: true }
                        Rectangle {
                            visible: Wallpaper.isApplying
                            implicitWidth: syncingLbl.implicitWidth + 18
                            implicitHeight: 24
                            radius: Theme.radiusPill
                            color: Theme.tertiaryContainer
                            Text {
                                id: syncingLbl
                                anchors.centerIn: parent
                                text: "Syncing colors..."
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeXs
                                color: Theme.onTertiaryContainer
                            }
                        }
                    }

                    Flickable {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        contentHeight: pageCol.implicitHeight + 16
                        boundsBehavior: Flickable.StopAtBounds

                        ColumnLayout {
                            id: pageCol
                            width: parent.width
                            spacing: 12

                            SectionCard {
                                visible: win.activeTab === "general"

                                RowLayout {
                                    Layout.fillWidth: true
                                    Column {
                                        Layout.fillWidth: true
                                        Text {
                                            text: "Auto-sync colors from wallpaper"
                                            font.family: Theme.fontFamily
                                            font.pixelSize: Theme.fontSizeSm
                                            font.weight: Font.Medium
                                            color: Theme.onSurface
                                        }
                                        Text {
                                            text: "Runs matugen 4.2.0 when applying images or videos"
                                            font.family: Theme.fontFamily
                                            font.pixelSize: Theme.fontSizeXs
                                            color: Theme.onSurfaceVariant
                                        }
                                    }
                                    TogglePill {
                                        checked: Config.autoColorSync
                                        onToggled: {
                                            Config.autoColorSync = !Config.autoColorSync;
                                            Config.save();
                                        }
                                    }
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    Column {
                                        Layout.fillWidth: true
                                        Text {
                                            text: "24-hour clock format"
                                            font.family: Theme.fontFamily
                                            font.pixelSize: Theme.fontSizeSm
                                            font.weight: Font.Medium
                                            color: Theme.onSurface
                                        }
                                        Text {
                                            text: "Applies to the top bar and desktop clock widget"
                                            font.family: Theme.fontFamily
                                            font.pixelSize: Theme.fontSizeXs
                                            color: Theme.onSurfaceVariant
                                        }
                                    }
                                    TogglePill {
                                        checked: Config.clock24h
                                        onToggled: {
                                            Config.clock24h = !Config.clock24h;
                                            Config.save();
                                        }
                                    }
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    Text {
                                        text: "Config file"
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSizeSm
                                        color: Theme.onSurfaceVariant
                                        Layout.fillWidth: true
                                    }
                                    Text {
                                        text: "~/.config/quickshell/my-shell/config.json"
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSizeXs
                                        color: Theme.primary
                                    }
                                }
                            }

                            SectionCard {
                                visible: win.activeTab === "appearance"

                                Text {
                                    text: "Active Wallpaper Palette"
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSizeSm
                                    font.weight: Font.Bold
                                    color: Theme.onSurface
                                }

                                GridLayout {
                                    Layout.fillWidth: true
                                    columns: 3
                                    columnSpacing: 8
                                    rowSpacing: 8

                                    Repeater {
                                        model: [
                                            { label: "Primary",   c: Theme.primary,             fg: Theme.onPrimary },
                                            { label: "Secondary", c: Theme.secondary,           fg: Theme.onSecondary },
                                            { label: "Tertiary",  c: Theme.tertiary,            fg: Theme.onTertiary },
                                            { label: "Surface",   c: Theme.surfaceContainer,    fg: Theme.onSurface },
                                            { label: "Elevated",  c: Theme.surfaceContainerHigh, fg: Theme.onSurface },
                                            { label: "Error",     c: Theme.error,               fg: Theme.onError }
                                        ]

                                        Rectangle {
                                            required property var modelData
                                            Layout.fillWidth: true
                                            Layout.preferredHeight: 48
                                            radius: Theme.radiusMd
                                            color: modelData.c
                                            border.width: 1
                                            border.color: Theme.border

                                            Text {
                                                anchors.centerIn: parent
                                                text: parent.modelData.label + "\n" + String(parent.modelData.c)
                                                horizontalAlignment: Text.AlignHCenter
                                                font.family: Theme.fontFamily
                                                font.pixelSize: Theme.fontSizeXs
                                                font.weight: Font.Medium
                                                color: parent.modelData.fg
                                            }
                                        }
                                    }
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    Text {
                                        text: "Color scheme"
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSizeSm
                                        color: Theme.onSurface
                                        Layout.fillWidth: true
                                    }
                                    Row {
                                        spacing: 6
                                        Repeater {
                                            model: win.schemeTypes
                                            Rectangle {
                                                required property string modelData
                                                readonly property bool sel: Config.schemeType === modelData
                                                implicitWidth: stLbl.implicitWidth + 14
                                                implicitHeight: 26
                                                radius: Theme.radiusPill
                                                color: sel ? Theme.primary : Theme.surfaceContainerHigh
                                                Text {
                                                    id: stLbl
                                                    anchors.centerIn: parent
                                                    text: parent.modelData.replace("scheme-", "")
                                                    font.family: Theme.fontFamily
                                                    font.pixelSize: Theme.fontSizeXs
                                                    color: parent.sel ? Theme.onPrimary : Theme.onSurface
                                                }
                                                MouseArea {
                                                    anchors.fill: parent
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: {
                                                        Config.schemeType = parent.modelData;
                                                        Config.save();
                                                        Wallpaper.syncCurrent();
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    Text {
                                        text: "Font family"
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSizeSm
                                        color: Theme.onSurfaceVariant
                                        Layout.fillWidth: true
                                    }
                                    Text {
                                        text: Theme.fontFamily
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSizeSm
                                        color: Theme.primary
                                    }
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    Text {
                                        text: "Top bar height"
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSizeSm
                                        color: Theme.onSurfaceVariant
                                        Layout.fillWidth: true
                                    }
                                    Text {
                                        text: Config.barHeight + " px (Iris compact)"
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSizeSm
                                        color: Theme.onSurface
                                    }
                                }
                            }

                            SectionCard {
                                visible: win.activeTab === "wallpaper"

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 8

                                    Rectangle {
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: 34
                                        radius: Theme.radiusMd
                                        color: Theme.surfaceContainerHigh
                                        border.width: 1
                                        border.color: manualPathInput.activeFocus ? Theme.primary : Theme.border

                                        TextInput {
                                            id: manualPathInput
                                            anchors.fill: parent
                                            anchors.leftMargin: 10
                                            anchors.rightMargin: 10
                                            verticalAlignment: TextInput.AlignVCenter
                                            font.family: Theme.fontFamily
                                            font.pixelSize: Theme.fontSizeXs
                                            color: Theme.onSurface
                                            clip: true
                                            text: Config.wallpaperPath
                                            onAccepted: Wallpaper.apply(text.trim())
                                        }
                                    }

                                    Rectangle {
                                        implicitWidth: 68
                                        implicitHeight: 34
                                        radius: Theme.radiusMd
                                        color: Theme.primary
                                        Text {
                                            anchors.centerIn: parent
                                            text: "Apply"
                                            font.family: Theme.fontFamily
                                            font.pixelSize: Theme.fontSizeXs
                                            font.weight: Font.Bold
                                            color: Theme.onPrimary
                                        }
                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: Wallpaper.apply(manualPathInput.text.trim())
                                        }
                                    }

                                    Rectangle {
                                        implicitWidth: 106
                                        implicitHeight: 34
                                        radius: Theme.radiusMd
                                        color: Theme.surfaceContainerHigh
                                        border.width: 1
                                        border.color: Theme.border
                                        Text {
                                            anchors.centerIn: parent
                                            text: "Reload Colors"
                                            font.family: Theme.fontFamily
                                            font.pixelSize: Theme.fontSizeXs
                                            color: Theme.onSurface
                                        }
                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: Wallpaper.syncCurrent()
                                        }
                                    }
                                }

                                Text {
                                    text: "Supports static images (.png, .jpg, .webp) and silent looping videos (.mp4, .webm, .mkv, .gif) via mpvpaper."
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSizeXs
                                    color: Theme.onSurfaceVariant
                                    wrapMode: Text.Wrap
                                    Layout.fillWidth: true
                                }

                                GridLayout {
                                    Layout.fillWidth: true
                                    columns: 2
                                    columnSpacing: 10
                                    rowSpacing: 10

                                    Repeater {
                                        model: win.wallpaperFiles

                                        Rectangle {
                                            id: wpCard
                                            required property var modelData
                                            readonly property bool active: Config.wallpaperPath === modelData.path

                                            Layout.fillWidth: true
                                            Layout.preferredHeight: 112
                                            radius: Theme.radiusMd
                                            color: Theme.surfaceContainer
                                            border.width: active ? 2 : 1
                                            border.color: active ? Theme.primary : Theme.border
                                            clip: true

                                            Image {
                                                anchors.fill: parent
                                                source: wpCard.modelData.isVideo ? "" : ("file://" + wpCard.modelData.path)
                                                fillMode: Image.PreserveAspectCrop
                                                asynchronous: true
                                                visible: !wpCard.modelData.isVideo
                                            }

                                            Rectangle {
                                                anchors.fill: parent
                                                visible: wpCard.modelData.isVideo
                                                color: Theme.surfaceContainerHigh
                                                Text {
                                                    anchors.centerIn: parent
                                                    text: "󰕧"
                                                    font.family: Theme.fontFamily
                                                    font.pixelSize: 28
                                                    color: Theme.primary
                                                }
                                            }

                                            Rectangle {
                                                anchors.top: parent.top
                                                anchors.right: parent.right
                                                anchors.margins: 6
                                                visible: wpCard.modelData.isVideo
                                                implicitWidth: 46
                                                implicitHeight: 18
                                                radius: Theme.radiusPill
                                                color: Theme.tertiary
                                                Text {
                                                    anchors.centerIn: parent
                                                    text: "VIDEO"
                                                    font.family: Theme.fontFamily
                                                    font.pixelSize: 9
                                                    font.weight: Font.Bold
                                                    color: Theme.onTertiary
                                                }
                                            }

                                            Rectangle {
                                                anchors.left: parent.left
                                                anchors.right: parent.right
                                                anchors.bottom: parent.bottom
                                                height: 26
                                                color: Qt.rgba(Theme.surfaceContainerLowest.r, Theme.surfaceContainerLowest.g, Theme.surfaceContainerLowest.b, 0.82)
                                                Text {
                                                    anchors.fill: parent
                                                    anchors.leftMargin: 8
                                                    anchors.rightMargin: 8
                                                    verticalAlignment: Text.AlignVCenter
                                                    elide: Text.ElideMiddle
                                                    text: wpCard.modelData.name
                                                    font.family: Theme.fontFamily
                                                    font.pixelSize: Theme.fontSizeXs
                                                    color: wpCard.active ? Theme.primary : Theme.onSurface
                                                }
                                            }

                                            MouseArea {
                                                anchors.fill: parent
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: {
                                                    manualPathInput.text = wpCard.modelData.path;
                                                    Wallpaper.apply(wpCard.modelData.path);
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            SectionCard {
                                visible: win.activeTab === "widgets"

                                RowLayout {
                                    Layout.fillWidth: true
                                    Column {
                                        Layout.fillWidth: true
                                        Text {
                                            text: "Clock Widget"
                                            font.family: Theme.fontFamily
                                            font.pixelSize: Theme.fontSizeSm
                                            font.weight: Font.Bold
                                            color: Theme.onSurface
                                        }
                                        Text {
                                            text: "WlrLayer.Bottom desktop clock tinted to wallpaper"
                                            font.family: Theme.fontFamily
                                            font.pixelSize: Theme.fontSizeXs
                                            color: Theme.onSurfaceVariant
                                        }
                                    }
                                    TogglePill {
                                        checked: Config.clockEnabled
                                        onToggled: {
                                            Config.clockEnabled = !Config.clockEnabled;
                                            Config.save();
                                        }
                                    }
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 6
                                    Text {
                                        text: "Presets:"
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSizeXs
                                        color: Theme.onSurfaceVariant
                                    }
                                    Repeater {
                                        model: [
                                            { label: "Top-Left", x: 48, y: 88 },
                                            { label: "Center-Top", x: 560, y: 120 },
                                            { label: "Mid-Left", x: 48, y: 320 }
                                        ]
                                        Rectangle {
                                            required property var modelData
                                            implicitWidth: pLbl.implicitWidth + 16
                                            implicitHeight: 24
                                            radius: Theme.radiusPill
                                            color: Theme.surfaceContainerHigh
                                            Text {
                                                id: pLbl
                                                anchors.centerIn: parent
                                                text: parent.modelData.label
                                                font.family: Theme.fontFamily
                                                font.pixelSize: Theme.fontSizeXs
                                                color: Theme.onSurface
                                            }
                                            MouseArea {
                                                anchors.fill: parent
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: {
                                                    Config.clockX = parent.modelData.x;
                                                    Config.clockY = parent.modelData.y;
                                                    Config.save();
                                                }
                                            }
                                        }
                                    }
                                    Item { Layout.fillWidth: true }
                                    Text {
                                        text: "X:" + Math.round(Config.clockX) + " Y:" + Math.round(Config.clockY)
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSizeXs
                                        color: Theme.primary
                                    }
                                }
                            }

                            SectionCard {
                                visible: win.activeTab === "widgets"

                                RowLayout {
                                    Layout.fillWidth: true
                                    Column {
                                        Layout.fillWidth: true
                                        Text {
                                            text: "Wave Audio Visualizer"
                                            font.family: Theme.fontFamily
                                            font.pixelSize: Theme.fontSizeSm
                                            font.weight: Font.Bold
                                            color: Theme.onSurface
                                        }
                                        Text {
                                            text: "Smooth cava-driven wave (SUPER + M)"
                                            font.family: Theme.fontFamily
                                            font.pixelSize: Theme.fontSizeXs
                                            color: Theme.onSurfaceVariant
                                        }
                                    }
                                    TogglePill {
                                        checked: Config.visualizerEnabled
                                        onToggled: {
                                            Config.visualizerEnabled = !Config.visualizerEnabled;
                                            Config.save();
                                        }
                                    }
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    Text {
                                        text: "Idle breathing wave"
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSizeSm
                                        color: Theme.onSurface
                                        Layout.fillWidth: true
                                    }
                                    TogglePill {
                                        checked: Config.visualizerIdleWave
                                        onToggled: {
                                            Config.visualizerIdleWave = !Config.visualizerIdleWave;
                                            Config.save();
                                        }
                                    }
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    Text {
                                        text: "Wallpaper gradient fill"
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSizeSm
                                        color: Theme.onSurface
                                        Layout.fillWidth: true
                                    }
                                    TogglePill {
                                        checked: Config.visualizerGradient
                                        onToggled: {
                                            Config.visualizerGradient = !Config.visualizerGradient;
                                            Config.save();
                                        }
                                    }
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    Text {
                                        text: "Bar resolution"
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSizeSm
                                        color: Theme.onSurface
                                        Layout.fillWidth: true
                                    }
                                    Row {
                                        spacing: 6
                                        Repeater {
                                            model: [32, 48, 64, 96]
                                            Rectangle {
                                                required property int modelData
                                                readonly property bool sel: Config.visualizerBars === modelData
                                                implicitWidth: 38
                                                implicitHeight: 24
                                                radius: Theme.radiusPill
                                                color: sel ? Theme.primary : Theme.surfaceContainerHigh
                                                Text {
                                                    anchors.centerIn: parent
                                                    text: parent.modelData
                                                    font.family: Theme.fontFamily
                                                    font.pixelSize: Theme.fontSizeXs
                                                    color: parent.sel ? Theme.onPrimary : Theme.onSurface
                                                }
                                                MouseArea {
                                                    anchors.fill: parent
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: {
                                                        Config.visualizerBars = parent.modelData;
                                                        Config.save();
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            SectionCard {
                                visible: win.activeTab === "audio"

                                RowLayout {
                                    Layout.fillWidth: true
                                    Text {
                                        text: Audio.icon() + "  Output Volume"
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSizeSm
                                        font.weight: Font.Bold
                                        color: Theme.onSurface
                                        Layout.fillWidth: true
                                    }
                                    Text {
                                        text: Audio.muted ? "Muted" : Audio.volumePercent + "%"
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSizeSm
                                        color: Audio.muted ? Theme.error : Theme.primary
                                    }
                                    TogglePill {
                                        checked: !Audio.muted
                                        onToggled: Audio.toggleMute()
                                    }
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 10
                                    Rectangle {
                                        implicitWidth: 28
                                        implicitHeight: 28
                                        radius: Theme.radiusPill
                                        color: Theme.surfaceContainerHigh
                                        Text { anchors.centerIn: parent; text: "-"; color: Theme.onSurface; font.family: Theme.fontFamily }
                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Audio.adjustVolume(-5) }
                                    }
                                    Rectangle {
                                        Layout.fillWidth: true
                                        implicitHeight: 8
                                        radius: 4
                                        color: Theme.surfaceContainerHighest
                                        Rectangle {
                                            width: parent.width * Math.min(1, Audio.volumePercent / 100)
                                            height: parent.height
                                            radius: 4
                                            color: Audio.muted ? Theme.error : Theme.primary
                                        }
                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: mouse => Audio.setVolume((mouse.x / width) * 100)
                                        }
                                    }
                                    Rectangle {
                                        implicitWidth: 28
                                        implicitHeight: 28
                                        radius: Theme.radiusPill
                                        color: Theme.surfaceContainerHigh
                                        Text { anchors.centerIn: parent; text: "+"; color: Theme.onSurface; font.family: Theme.fontFamily }
                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Audio.adjustVolume(5) }
                                    }
                                }

                                Text {
                                    text: "Output Sinks"
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSizeXs
                                    color: Theme.onSurfaceVariant
                                }

                                Repeater {
                                    model: Audio.outputSinks
                                    Rectangle {
                                        required property var modelData
                                        readonly property bool isCurrent: Audio.sink && modelData.id === Audio.sink.id
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: 34
                                        radius: Theme.radiusMd
                                        color: isCurrent ? Theme.primaryContainer : Theme.surfaceContainerHigh
                                        RowLayout {
                                            anchors.fill: parent
                                            anchors.leftMargin: 12
                                            anchors.rightMargin: 12
                                            Text {
                                                text: isCurrent ? "󰄬" : "󰓃"
                                                font.family: Theme.fontFamily
                                                color: isCurrent ? Theme.onPrimaryContainer : Theme.onSurfaceVariant
                                            }
                                            Text {
                                                text: modelData.nickname || modelData.description || modelData.name
                                                font.family: Theme.fontFamily
                                                font.pixelSize: Theme.fontSizeXs
                                                color: isCurrent ? Theme.onPrimaryContainer : Theme.onSurface
                                                Layout.fillWidth: true
                                                elide: Text.ElideRight
                                            }
                                        }
                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: Audio.selectSink(parent.modelData)
                                        }
                                    }
                                }
                            }

                            SectionCard {
                                visible: win.activeTab === "audio"

                                RowLayout {
                                    Layout.fillWidth: true
                                    Column {
                                        Layout.fillWidth: true
                                        Text {
                                            text: "Notification Tone"
                                            font.family: Theme.fontFamily
                                            font.pixelSize: Theme.fontSizeSm
                                            font.weight: Font.Bold
                                            color: Theme.onSurface
                                        }
                                        Text {
                                            text: Config.notificationSoundEnabled ? "Enabled (pw-play / paplay / ffplay)" : "Muted"
                                            font.family: Theme.fontFamily
                                            font.pixelSize: Theme.fontSizeXs
                                            color: Theme.onSurfaceVariant
                                        }
                                    }
                                    TogglePill {
                                        checked: Config.notificationSoundEnabled
                                        onToggled: {
                                            Config.notificationSoundEnabled = !Config.notificationSoundEnabled;
                                            Config.save();
                                        }
                                    }
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 8

                                    Rectangle {
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: 34
                                        radius: Theme.radiusMd
                                        color: Theme.surfaceContainerHigh
                                        border.width: 1
                                        border.color: soundPathInput.activeFocus ? Theme.primary : Theme.border

                                        TextInput {
                                            id: soundPathInput
                                            anchors.fill: parent
                                            anchors.leftMargin: 10
                                            anchors.rightMargin: 10
                                            verticalAlignment: TextInput.AlignVCenter
                                            font.family: Theme.fontFamily
                                            font.pixelSize: Theme.fontSizeXs
                                            color: Theme.onSurface
                                            clip: true
                                            text: Config.notificationSoundPath
                                            onAccepted: {
                                                Config.notificationSoundPath = text.trim();
                                                Config.save();
                                            }
                                        }
                                    }

                                    Rectangle {
                                        implicitWidth: 64
                                        implicitHeight: 34
                                        radius: Theme.radiusMd
                                        color: Theme.surfaceContainerHigh
                                        border.width: 1
                                        border.color: Theme.border
                                        Text {
                                            anchors.centerIn: parent
                                            text: "Apply"
                                            font.family: Theme.fontFamily
                                            font.pixelSize: Theme.fontSizeXs
                                            color: Theme.onSurface
                                        }
                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                Config.notificationSoundPath = soundPathInput.text.trim();
                                                Config.save();
                                            }
                                        }
                                    }

                                    Rectangle {
                                        implicitWidth: 64
                                        implicitHeight: 34
                                        radius: Theme.radiusMd
                                        color: Theme.primary
                                        Text {
                                            anchors.centerIn: parent
                                            text: "Test"
                                            font.family: Theme.fontFamily
                                            font.pixelSize: Theme.fontSizeXs
                                            font.weight: Font.Bold
                                            color: Theme.onPrimary
                                        }
                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                Config.notificationSoundPath = soundPathInput.text.trim();
                                                Config.save();
                                                if (win.shellRoot)
                                                    win.shellRoot.testNotificationSound();
                                            }
                                        }
                                    }
                                }

                                Flow {
                                    Layout.fillWidth: true
                                    spacing: 6

                                    Repeater {
                                        model: win.soundFiles
                                        Rectangle {
                                            required property var modelData
                                            readonly property bool sel: Config.notificationSoundPath === modelData.path
                                            implicitWidth: sndChipTxt.implicitWidth + 16
                                            implicitHeight: 24
                                            radius: Theme.radiusPill
                                            color: sel ? Theme.primaryContainer : Theme.surfaceContainerHigh
                                            border.width: 1
                                            border.color: sel ? Theme.primary : Theme.border

                                            Text {
                                                id: sndChipTxt
                                                anchors.centerIn: parent
                                                text: parent.modelData.name
                                                font.family: Theme.fontFamily
                                                font.pixelSize: Theme.fontSizeXs
                                                color: parent.sel ? Theme.onPrimaryContainer : Theme.onSurface
                                            }

                                            MouseArea {
                                                anchors.fill: parent
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: {
                                                    soundPathInput.text = parent.modelData.path;
                                                    Config.notificationSoundPath = parent.modelData.path;
                                                    Config.save();
                                                    if (win.shellRoot)
                                                        win.shellRoot.testNotificationSound();
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            SectionCard {
                                visible: win.activeTab === "display"

                                Repeater {
                                    model: win.monitors
                                    Rectangle {
                                        required property var modelData
                                        Layout.fillWidth: true
                                        implicitHeight: monCol.implicitHeight + 16
                                        radius: Theme.radiusMd
                                        color: Theme.surfaceContainerHigh
                                        Column {
                                            id: monCol
                                            anchors.fill: parent
                                            anchors.margins: 10
                                            spacing: 4
                                            Text {
                                                text: "󰍹  " + modelData.name + "  (" + modelData.width + "x" + modelData.height + " @ " + Math.round(modelData.refreshRate) + "Hz)"
                                                font.family: Theme.fontFamily
                                                font.pixelSize: Theme.fontSizeSm
                                                font.weight: Font.Bold
                                                color: Theme.primary
                                            }
                                            Text {
                                                text: "Scale: " + modelData.scale + "   •   Reserved: [" + (modelData.reserved ? modelData.reserved.join(", ") : "") + "]"
                                                font.family: Theme.fontFamily
                                                font.pixelSize: Theme.fontSizeXs
                                                color: Theme.onSurfaceVariant
                                            }
                                        }
                                    }
                                }
                            }

                            SectionCard {
                                visible: win.activeTab === "keybinds"

                                Repeater {
                                    model: win.keybindList
                                    RowLayout {
                                        required property var modelData
                                        Layout.fillWidth: true
                                        Rectangle {
                                            implicitWidth: Math.max(150, kbTxt.implicitWidth + 16)
                                            implicitHeight: 24
                                            radius: Theme.radiusSm
                                            color: Theme.surfaceContainerHigh
                                            border.width: 1
                                            border.color: Theme.border
                                            Text {
                                                id: kbTxt
                                                anchors.centerIn: parent
                                                text: modelData.keys
                                                font.family: Theme.fontFamily
                                                font.pixelSize: Theme.fontSizeXs
                                                font.weight: Font.Bold
                                                color: Theme.primary
                                            }
                                        }
                                        Text {
                                            text: modelData.desc
                                            font.family: Theme.fontFamily
                                            font.pixelSize: Theme.fontSizeXs
                                            color: Theme.onSurface
                                            Layout.fillWidth: true
                                        }
                                    }
                                }
                            }

                            SectionCard {
                                visible: win.activeTab === "system"

                                GridLayout {
                                    Layout.fillWidth: true
                                    columns: 2
                                    columnSpacing: 10
                                    rowSpacing: 10

                                    Repeater {
                                        model: [
                                            { label: "CPU Usage", val: SystemState.cpuPercent + "%", icon: "󰍛" },
                                            { label: "Memory",    val: SystemState.memUsedGb + " / " + SystemState.memTotalGb + " GB (" + SystemState.memPercent + "%)", icon: "󰘚" },
                                            { label: "Battery",   val: SystemState.hasBattery ? (SystemState.batteryPercent + "%" + (SystemState.charging ? " (Charging)" : "")) : "AC", icon: SystemState.batteryIcon() },
                                            { label: "Thermal",   val: SystemState.tempC > 0 ? (SystemState.tempC + " °C") : "N/A", icon: "󰔏" }
                                        ]

                                        Rectangle {
                                            required property var modelData
                                            Layout.fillWidth: true
                                            Layout.preferredHeight: 56
                                            radius: Theme.radiusMd
                                            color: Theme.surfaceContainerHigh
                                            Column {
                                                anchors.centerIn: parent
                                                spacing: 2
                                                Text {
                                                    anchors.horizontalCenter: parent.horizontalCenter
                                                    text: modelData.icon + "  " + modelData.label
                                                    font.family: Theme.fontFamily
                                                    font.pixelSize: Theme.fontSizeXs
                                                    color: Theme.onSurfaceVariant
                                                }
                                                Text {
                                                    anchors.horizontalCenter: parent.horizontalCenter
                                                    text: modelData.val
                                                    font.family: Theme.fontFamily
                                                    font.pixelSize: Theme.fontSizeSm
                                                    font.weight: Font.Bold
                                                    color: Theme.primary
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
