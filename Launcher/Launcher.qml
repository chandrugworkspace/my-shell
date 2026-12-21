import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import ".."
import "../Services"

PanelWindow {
    id: win

    property var shellRoot: null
    property string query: ""
    property int selectedIndex: 0
    property string activeCategory: "ALL"
    property string clockTime: ""
    property string dateStr: ""
    property string greeting: "GOOD DAY"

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

    readonly property string style: Config.launcherStyle || "hero"
    readonly property string bannerSource: {
        const custom = (!Config.launcherFollowWallpaper && Config.launcherBannerPath) ? Config.launcherBannerPath.trim() : "";
        const p = custom || Wallpaper.activeFramePath || Config.wallpaperPath || "";
        return (p && !Wallpaper.isVideo(p)) ? ("file://" + p) : "";
    }

    function updateClock() {
        const now = new Date();
        win.clockTime = Qt.formatDateTime(now, Config.clock24h ? "HH:mm" : "hh:mm AP");
        win.dateStr = Qt.formatDateTime(now, "dddd, MMM d");
        const h = now.getHours();
        win.greeting = h < 12 ? "GOOD MORNING" : (h < 18 ? "GOOD AFTERNOON" : "GOOD EVENING");
    }

    Timer {
        interval: 1000
        running: win.visible
        repeat: true
        triggeredOnStart: true
        onTriggered: win.updateClock()
    }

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
            if (!q) score = 1;
            else if (name.indexOf(q) === 0) score = 100;
            else if (name.indexOf(q) > 0) score = 60;
            else if (generic.indexOf(q) >= 0) score = 40;
            else if (comment.indexOf(q) >= 0) score = 20;
            else continue;
            scored.push({ app: app, score: score });
        }
        scored.sort((a, b) => {
            if (b.score !== a.score) return b.score - a.score;
            return (a.app.name || "").localeCompare(b.app.name || "");
        });
        const limit = win.style === "kairos" ? 20 : 40;
        const out = [];
        for (let i = 0; i < Math.min(limit, scored.length); i++)
            out.push(scored[i].app);
        return out;
    }

    function close() {
        if (win.shellRoot)
            win.shellRoot.launcherOpen = false;
    }

    function launchApp(app) {
        if (!app)
            return;
        if (app.runInTerminal) {
            const raw = (app.execString || "").replace(/%[fFuUdDnNickvm]/g, "").trim();
            if (raw) {
                Quickshell.execDetached(["kitty", "-e", "sh", "-c", raw]);
                win.close();
                return;
            }
        }
        app.execute();
        win.close();
    }

    function launchSelected() {
        if (win.results.length === 0)
            return;
        const idx = Math.max(0, Math.min(win.results.length - 1, win.selectedIndex));
        win.launchApp(win.results[idx]);
    }

    onVisibleChanged: {
        if (win.visible) {
            win.query = "";
            win.selectedIndex = 0;
            win.activeCategory = "ALL";
            win.updateClock();
            if (win.style === "hero") heroInput.text = "";
            if (win.style === "main") mainInput.text = "";
            if (win.style === "okshell") okInput.text = "";
            if (win.style === "kairos") kairosInput.text = "";
            focusTimer.restart();
        }
    }

    Timer {
        id: focusTimer
        interval: 20
        onTriggered: {
            if (win.style === "hero") heroInput.forceActiveFocus();
            else if (win.style === "main") mainInput.forceActiveFocus();
            else if (win.style === "okshell") okInput.forceActiveFocus();
            else if (win.style === "kairos") kairosInput.forceActiveFocus();
        }
    }

    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.56)
        MouseArea { anchors.fill: parent; onClicked: win.close() }
    }

    Item {
        visible: win.style === "hero"
        anchors.centerIn: parent
        width: Math.min(780, parent.width - 64)
        height: win.query.length > 0 ? 520 : 250

        MouseArea { anchors.fill: parent }

        ColumnLayout {
            anchors.fill: parent
            spacing: 12

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 240
                radius: Theme.radiusXl
                color: Theme.surfaceContainerLowest
                border.width: 1
                border.color: Theme.borderStrong
                clip: true

                Image {
                    anchors.fill: parent
                    source: win.bannerSource
                    fillMode: Image.PreserveAspectCrop
                    opacity: 0.48
                    visible: win.bannerSource !== ""
                }

                Rectangle {
                    anchors.fill: parent
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: Qt.rgba(Theme.surfaceContainerLowest.r, Theme.surfaceContainerLowest.g, Theme.surfaceContainerLowest.b, 0.72) }
                        GradientStop { position: 0.55; color: Qt.rgba(Theme.surfaceContainerLowest.r, Theme.surfaceContainerLowest.g, Theme.surfaceContainerLowest.b, 0.42) }
                        GradientStop { position: 1.0; color: Qt.rgba(Theme.surfaceContainerLowest.r, Theme.surfaceContainerLowest.g, Theme.surfaceContainerLowest.b, 0.85) }
                    }
                }

                Column {
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.margins: 24
                    spacing: 2
                    Text {
                        text: win.greeting
                        font.family: Theme.fontFamily
                        font.pixelSize: 10
                        font.letterSpacing: 1.6
                        font.weight: Font.Bold
                        color: Theme.primary
                    }
                    Text {
                        text: win.clockTime
                        font.family: Theme.fontFamily
                        font.pixelSize: 34
                        font.weight: Font.Bold
                        color: Theme.fg
                    }
                }

                Column {
                    anchors.top: parent.top
                    anchors.right: parent.right
                    anchors.margins: 24
                    spacing: 2
                    Text {
                        anchors.right: parent.right
                        text: SystemState.tempC > 0 ? (SystemState.tempC + "°C") : "CachyOS"
                        font.family: Theme.fontFamily
                        font.pixelSize: 18
                        font.weight: Font.Bold
                        color: Theme.fg
                    }
                    Text {
                        anchors.right: parent.right
                        text: win.dateStr
                        font.family: Theme.fontFamily
                        font.pixelSize: 10
                        color: Theme.fgMuted
                    }
                }

                ColumnLayout {
                    anchors.centerIn: parent
                    anchors.verticalCenterOffset: 24
                    width: Math.min(460, parent.width - 80)
                    spacing: 12

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 40
                        radius: 20
                        color: Qt.rgba(Theme.surfaceContainerLowest.r, Theme.surfaceContainerLowest.g, Theme.surfaceContainerLowest.b, 0.78)
                        border.width: 1
                        border.color: heroInput.activeFocus ? Theme.primary : Theme.borderStrong

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 16
                            anchors.rightMargin: 16
                            spacing: 8
                            Text { text: "󰍉"; font.family: Theme.fontFamily; font.pixelSize: 14; color: Theme.primary }
                            TextInput {
                                id: heroInput
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                verticalAlignment: TextInput.AlignVCenter
                                font.family: Theme.fontFamily
                                font.pixelSize: 11
                                color: Theme.fg
                                clip: true
                                onTextChanged: { win.query = text; win.selectedIndex = 0; }
                                Keys.onEscapePressed: win.close()
                                Keys.onReturnPressed: win.launchSelected()
                                Keys.onDownPressed: { if (win.results.length > 0) win.selectedIndex = (win.selectedIndex + 1) % win.results.length; }
                                Keys.onUpPressed: { if (win.results.length > 0) win.selectedIndex = (win.selectedIndex - 1 + win.results.length) % win.results.length; }
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    visible: !heroInput.text
                                    text: "TYPE TO SEARCH..."
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 10
                                    font.letterSpacing: 1.4
                                    color: Theme.fgMuted
                                }
                            }
                        }
                    }

                    Row {
                        Layout.alignment: Qt.AlignHCenter
                        spacing: 8
                        Repeater {
                            model: ["ALL", "APP", "FILE", "REC"]
                            Rectangle {
                                required property string modelData
                                readonly property bool sel: win.activeCategory === modelData
                                implicitWidth: 46
                                implicitHeight: 24
                                radius: 12
                                color: sel ? Theme.primary : Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, 0.85)
                                border.width: 1
                                border.color: sel ? Theme.primary : Theme.border
                                Text {
                                    anchors.centerIn: parent
                                    text: parent.modelData
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 9
                                    font.weight: Font.Bold
                                    color: parent.sel ? Theme.fgPrimary : Theme.fg
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: win.activeCategory = parent.modelData
                                }
                            }
                        }
                    }
                }
            }

            Rectangle {
                visible: win.query.length > 0
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: Theme.radiusLg
                color: Qt.rgba(Theme.surfaceContainerLowest.r, Theme.surfaceContainerLowest.g, Theme.surfaceContainerLowest.b, 0.96)
                border.width: 1
                border.color: Theme.borderStrong
                clip: true

                ListView {
                    anchors.fill: parent
                    anchors.margins: 10
                    clip: true
                    spacing: 4
                    model: win.results
                    delegate: Rectangle {
                        id: hr
                        required property var modelData
                        required property int index
                        readonly property bool sel: win.selectedIndex === index
                        width: parent ? parent.width : 500
                        height: 44
                        radius: Theme.radiusMd
                        color: sel ? Theme.primaryContainer : (hm.containsMouse ? Theme.surfaceContainerHigh : "transparent")
                        RowLayout {
                            anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12; spacing: 10
                            IconImage { width: 22; height: 22; source: Quickshell.iconPath(hr.modelData.icon || "application-x-executable", true) }
                            Text { Layout.fillWidth: true; text: hr.modelData.name || ""; font.family: Theme.fontFamily; font.pixelSize: 11; font.weight: hr.sel ? Font.Bold : Font.Medium; color: hr.sel ? Theme.fgPrimaryContainer : Theme.fg; elide: Text.ElideRight }
                        }
                        MouseArea { id: hm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onEntered: win.selectedIndex = hr.index; onClicked: { win.launchApp(hr.modelData); } }
                    }
                }
            }
        }
    }

    Rectangle {
        visible: win.style === "main"
        anchors.centerIn: parent
        width: 580
        height: 480
        radius: Theme.radiusXl
        color: Qt.rgba(Theme.surfaceContainerLowest.r, Theme.surfaceContainerLowest.g, Theme.surfaceContainerLowest.b, 0.96)
        border.width: 1
        border.color: Theme.borderStrong
        clip: true

        MouseArea { anchors.fill: parent }

        ColumnLayout {
            anchors.fill: parent
            spacing: 0

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 116
                color: Theme.surfaceContainerLow
                clip: true

                Image { anchors.fill: parent; source: win.bannerSource; fillMode: Image.PreserveAspectCrop; opacity: 0.42; visible: win.bannerSource !== "" }
                RowLayout {
                    anchors.fill: parent; anchors.margins: 20
                    Column {
                        Layout.fillWidth: true
                        Text { text: win.greeting; font.family: Theme.fontFamily; font.pixelSize: 9; color: Theme.primary; font.weight: Font.Bold }
                        Text { text: win.clockTime; font.family: Theme.fontFamily; font.pixelSize: 28; font.weight: Font.Bold; color: Theme.fg }
                    }
                    Text { text: win.dateStr; font.family: Theme.fontFamily; font.pixelSize: 10; color: Theme.fgMuted }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                anchors.margins: 14
                spacing: 10

                Rectangle {
                    Layout.fillWidth: true; Layout.preferredHeight: 40; Layout.margins: 12; Layout.bottomMargin: 0
                    radius: Theme.radiusPill; color: Theme.surfaceContainerLow; border.width: 1; border.color: mainInput.activeFocus ? Theme.primary : Theme.border
                    RowLayout {
                        anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 14; spacing: 8
                        Text { text: "󰍉"; font.family: Theme.fontFamily; color: Theme.primary }
                        TextInput {
                            id: mainInput; Layout.fillWidth: true; Layout.fillHeight: true; verticalAlignment: TextInput.AlignVCenter
                            font.family: Theme.fontFamily; font.pixelSize: 11; color: Theme.fg; clip: true
                            onTextChanged: { win.query = text; win.selectedIndex = 0; }
                            Keys.onEscapePressed: win.close(); Keys.onReturnPressed: win.launchSelected()
                            Keys.onDownPressed: { if (win.results.length > 0) win.selectedIndex = (win.selectedIndex + 1) % win.results.length; }
                            Keys.onUpPressed: { if (win.results.length > 0) win.selectedIndex = (win.selectedIndex - 1 + win.results.length) % win.results.length; }
                        }
                    }
                }

                ListView {
                    Layout.fillWidth: true; Layout.fillHeight: true; Layout.leftMargin: 12; Layout.rightMargin: 12; Layout.bottomMargin: 12
                    clip: true; spacing: 4; model: win.results
                    delegate: Rectangle {
                        id: mr; required property var modelData; required property int index
                        readonly property bool sel: win.selectedIndex === index
                        width: parent ? parent.width : 540; height: 42; radius: Theme.radiusMd
                        color: sel ? Theme.primaryContainer : (mm.containsMouse ? Theme.surfaceContainerHigh : "transparent")
                        RowLayout {
                            anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12; spacing: 10
                            IconImage { width: 22; height: 22; source: Quickshell.iconPath(mr.modelData.icon || "application-x-executable", true) }
                            Text { Layout.fillWidth: true; text: mr.modelData.name || ""; font.family: Theme.fontFamily; font.pixelSize: 11; color: mr.sel ? Theme.fgPrimaryContainer : Theme.fg; elide: Text.ElideRight }
                        }
                        MouseArea { id: mm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onEntered: win.selectedIndex = mr.index; onClicked: { win.launchApp(mr.modelData); } }
                    }
                }
            }
        }
    }

    Rectangle {
        visible: win.style === "okshell"
        anchors.centerIn: parent
        width: 480
        height: 440
        radius: 10
        color: Qt.rgba(Theme.surfaceContainerLowest.r, Theme.surfaceContainerLowest.g, Theme.surfaceContainerLowest.b, 0.96)
        border.width: 1
        border.color: Theme.borderStrong

        MouseArea { anchors.fill: parent }

        ColumnLayout {
            anchors.fill: parent; anchors.margins: 14; spacing: 10
            Rectangle {
                Layout.fillWidth: true; Layout.preferredHeight: 38; radius: 6
                color: Theme.surfaceContainerLow; border.width: 1; border.color: okInput.activeFocus ? Theme.primary : Theme.border
                RowLayout {
                    anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12; spacing: 8
                    Text { text: "󰍉"; font.family: Theme.fontFamily; color: Theme.fgMuted }
                    TextInput {
                        id: okInput; Layout.fillWidth: true; Layout.fillHeight: true; verticalAlignment: TextInput.AlignVCenter
                        font.family: Theme.fontFamily; font.pixelSize: 11; color: Theme.fg; clip: true
                        onTextChanged: { win.query = text; win.selectedIndex = 0; }
                        Keys.onEscapePressed: win.close(); Keys.onReturnPressed: win.launchSelected()
                        Keys.onDownPressed: { if (win.results.length > 0) win.selectedIndex = (win.selectedIndex + 1) % win.results.length; }
                        Keys.onUpPressed: { if (win.results.length > 0) win.selectedIndex = (win.selectedIndex - 1 + win.results.length) % win.results.length; }
                    }
                }
            }
            ListView {
                Layout.fillWidth: true; Layout.fillHeight: true; clip: true; spacing: 4; model: win.results
                delegate: Rectangle {
                    id: okr; required property var modelData; required property int index
                    readonly property bool sel: win.selectedIndex === index
                    width: parent ? parent.width : 440; height: 40; radius: 6
                    color: sel ? Theme.primaryContainer : (om.containsMouse ? Theme.surfaceContainerHigh : "transparent")
                    RowLayout {
                        anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10; spacing: 10
                        IconImage { width: 20; height: 20; source: Quickshell.iconPath(okr.modelData.icon || "application-x-executable", true) }
                        Text { Layout.fillWidth: true; text: okr.modelData.name || ""; font.family: Theme.fontFamily; font.pixelSize: 11; color: okr.sel ? Theme.fgPrimaryContainer : Theme.fg; elide: Text.ElideRight }
                    }
                    MouseArea { id: om; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onEntered: win.selectedIndex = okr.index; onClicked: { win.launchApp(okr.modelData); } }
                }
            }
        }
    }

    Rectangle {
        visible: win.style === "kairos"
        anchors.centerIn: parent
        width: 560
        height: 480
        radius: Theme.radiusXl
        color: Qt.rgba(Theme.surfaceContainerLowest.r, Theme.surfaceContainerLowest.g, Theme.surfaceContainerLowest.b, 0.96)
        border.width: 1
        border.color: Theme.borderStrong

        MouseArea { anchors.fill: parent }

        ColumnLayout {
            anchors.fill: parent; anchors.margins: 18; spacing: 14
            Text {
                Layout.alignment: Qt.AlignHCenter
                text: win.clockTime
                font.family: Theme.fontFamily
                font.pixelSize: 28
                font.weight: Font.Bold
                color: Theme.primary
            }
            Rectangle {
                Layout.fillWidth: true; Layout.preferredHeight: 38; radius: 19
                color: Theme.surfaceContainerLow; border.width: 1; border.color: kairosInput.activeFocus ? Theme.primary : Theme.border
                RowLayout {
                    anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 14; spacing: 8
                    Text { text: "󰍉"; font.family: Theme.fontFamily; color: Theme.primary }
                    TextInput {
                        id: kairosInput; Layout.fillWidth: true; Layout.fillHeight: true; verticalAlignment: TextInput.AlignVCenter
                        font.family: Theme.fontFamily; font.pixelSize: 11; color: Theme.fg; clip: true
                        onTextChanged: { win.query = text; win.selectedIndex = 0; }
                        Keys.onEscapePressed: win.close(); Keys.onReturnPressed: win.launchSelected()
                        Keys.onRightPressed: { if (win.results.length > 0) win.selectedIndex = (win.selectedIndex + 1) % win.results.length; }
                        Keys.onLeftPressed: { if (win.results.length > 0) win.selectedIndex = (win.selectedIndex - 1 + win.results.length) % win.results.length; }
                    }
                }
            }
            GridView {
                Layout.fillWidth: true; Layout.fillHeight: true; clip: true
                cellWidth: 104; cellHeight: 88
                model: win.results
                delegate: Rectangle {
                    id: kg; required property var modelData; required property int index
                    readonly property bool sel: win.selectedIndex === index
                    width: 96; height: 80; radius: Theme.radiusMd
                    color: sel ? Theme.primaryContainer : (km.containsMouse ? Theme.surfaceContainerHigh : Theme.surfaceContainerLow)
                    border.width: 1; border.color: sel ? Theme.primary : Theme.border
                    Column {
                        anchors.centerIn: parent; spacing: 6; width: parent.width - 12
                        IconImage { anchors.horizontalCenter: parent.horizontalCenter; width: 32; height: 32; source: Quickshell.iconPath(kg.modelData.icon || "application-x-executable", true) }
                        Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; text: kg.modelData.name || ""; font.family: Theme.fontFamily; font.pixelSize: 9; color: kg.sel ? Theme.fgPrimaryContainer : Theme.fg }
                    }
                    MouseArea { id: km; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onEntered: win.selectedIndex = kg.index; onClicked: { win.launchApp(kg.modelData); } }
                }
            }
        }
    }
}
