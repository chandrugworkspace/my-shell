import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Widgets
import ".."
import "../Services"

PanelWindow {
    id: bar

    required property ShellScreen modelData
    property var shellRoot: null

    readonly property string style: Config.barStyle || "island"
    readonly property bool isSidebar: bar.style === "sidebar"

    screen: modelData
    anchors {
        top: true
        left: true
        right: !bar.isSidebar
        bottom: bar.isSidebar
    }
    implicitHeight: bar.isSidebar ? 0 : (bar.style === "orpheus" ? 32 : 42)
    implicitWidth: bar.isSidebar ? 44 : 0
    exclusiveZone: bar.isSidebar ? 44 : (bar.style === "orpheus" ? 32 : 42)
    color: "transparent"

    property string clockTime: ""
    property string clockHour: ""
    property string clockMin: ""
    property string clockAmPm: ""
    property string clockShort: ""
    property string clockDate: ""
    property bool colonVisible: true

    readonly property var activeAppList: {
        const list = Hyprland.toplevels ? Hyprland.toplevels.values : [];
        const seen = {};
        const out = [];
        for (let i = 0; i < list.length; i++) {
            const w = list[i];
            if (!w) continue;
            const ipc = w.lastIpcObject || {};
            if (ipc.mapped === false) continue;
            const cls = ((w.wayland && w.wayland.appId) || ipc.class || "").trim();
            const title = (w.title || ipc.title || "").trim();
            if (!cls && !title) continue;
            if (title.toLowerCase() === "untitled" && !cls) continue;
            if (cls.toLowerCase() === "steam" && ipc.floating && (!title || title === "Steam" || title.length <= 2))
                continue;
            const key = cls ? cls.toLowerCase() : title.toLowerCase();
            if (seen[key]) continue;
            seen[key] = true;
            out.push({
                address: w.address,
                appClass: cls,
                title: title
            });
            if (out.length >= 6) break;
        }
        return out;
    }

    function updateClock() {
        const now = new Date();
        const h24 = now.getHours();
        const h12 = (h24 % 12 === 0) ? 12 : (h24 % 12);
        clockHour = (h12 < 10 ? "0" : "") + h12;
        clockAmPm = h24 >= 12 ? "PM" : "AM";
        clockMin = Qt.formatDateTime(now, "mm");
        clockTime = Qt.formatDateTime(now, Config.clock24h ? "HH:mm" : "hh:mm AP");
        clockShort = Qt.formatDateTime(now, "HH\nmm");
        clockDate = Qt.formatDateTime(now, "ddd d MMM");
        colonVisible = !colonVisible;
    }

    Timer {
        interval: 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: bar.updateClock()
    }

    Item {
        visible: bar.style === "island"
        anchors.fill: parent
        anchors.topMargin: 6; anchors.leftMargin: 10; anchors.rightMargin: 10; anchors.bottomMargin: 2

        RowLayout {
            id: leftGroup
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8

            Rectangle {
                Layout.preferredWidth: 34
                Layout.preferredHeight: 34
                radius: 17
                color: qm.containsMouse ? Theme.primaryContainer : Qt.rgba(Theme.surfaceContainerLowest.r, Theme.surfaceContainerLowest.g, Theme.surfaceContainerLowest.b, 0.92)
                border.width: 1
                border.color: qm.containsMouse ? Theme.primary : Theme.border

                Text {
                    anchors.centerIn: parent
                    text: "󰣇"
                    font.family: Theme.fontFamily
                    font.pixelSize: 14
                    color: qm.containsMouse ? Theme.fgPrimaryContainer : Theme.primary
                }
                MouseArea {
                    id: qm
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: { if (bar.shellRoot) bar.shellRoot.toggleQuickSettings(); }
                }
            }

            Rectangle {
                Layout.preferredHeight: 34
                Layout.preferredWidth: wsWrap.implicitWidth + 18
                radius: 17
                color: Qt.rgba(Theme.surfaceContainerLowest.r, Theme.surfaceContainerLowest.g, Theme.surfaceContainerLowest.b, 0.92)
                border.width: 1
                border.color: Theme.border

                RowLayout {
                    id: wsWrap
                    anchors.centerIn: parent
                    Workspaces {}
                }
            }

            Rectangle {
                Layout.preferredHeight: 34
                Layout.preferredWidth: eqWrap.implicitWidth + 18
                radius: 17
                color: (bar.shellRoot && bar.shellRoot.eqOpen)
                    ? Theme.primaryContainer
                    : Qt.rgba(Theme.surfaceContainerLowest.r, Theme.surfaceContainerLowest.g, Theme.surfaceContainerLowest.b, 0.92)
                border.width: 1
                border.color: (bar.shellRoot && bar.shellRoot.eqOpen) ? Theme.primary : Theme.border

                Item {
                    id: eqWrap
                    anchors.centerIn: parent
                    implicitWidth: 34
                    implicitHeight: 24
                    AudioEq { anchors.centerIn: parent; shellRoot: bar.shellRoot }
                }
            }
        }

        RowLayout {
            anchors.centerIn: parent
            spacing: 8

            Rectangle {
                Layout.preferredHeight: 34
                Layout.preferredWidth: clkRow.implicitWidth + 22
                radius: 17
                color: (bar.shellRoot && bar.shellRoot.calendarOpen)
                    ? Theme.primaryContainer
                    : (clkMouse.containsMouse ? Theme.surfaceContainerHigh : Qt.rgba(Theme.surfaceContainerLowest.r, Theme.surfaceContainerLowest.g, Theme.surfaceContainerLowest.b, 0.92))
                border.width: 1
                border.color: (bar.shellRoot && bar.shellRoot.calendarOpen) ? Theme.primary : Theme.border
                scale: clkMouse.containsMouse ? 1.04 : 1.0
                Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

                Row {
                    id: clkRow
                    anchors.centerIn: parent
                    spacing: 1
                    Text { text: bar.clockHour; font.family: Theme.fontFamily; font.pixelSize: 11; font.weight: Font.Bold; color: (bar.shellRoot && bar.shellRoot.calendarOpen) ? Theme.fgPrimaryContainer : Theme.primary }
                    Text { text: ":"; opacity: bar.colonVisible ? 1.0 : 0.25; Behavior on opacity { NumberAnimation { duration: 220 } } font.family: Theme.fontFamily; font.pixelSize: 11; font.weight: Font.Bold; color: Theme.secondary }
                    Text { text: bar.clockMin; font.family: Theme.fontFamily; font.pixelSize: 11; font.weight: Font.Bold; color: (bar.shellRoot && bar.shellRoot.calendarOpen) ? Theme.fgPrimaryContainer : Theme.fg }
                    Text { text: " " + bar.clockAmPm; font.family: Theme.fontFamily; font.pixelSize: 9; font.weight: Font.Bold; color: Theme.fgMuted; anchors.verticalCenter: parent.verticalCenter }
                }

                MouseArea {
                    id: clkMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: { if (bar.shellRoot) bar.shellRoot.toggleCalendar(); }
                }
            }

            Rectangle {
                Layout.preferredHeight: 34
                Layout.preferredWidth: Math.max(44, cRow.implicitWidth + 18)
                radius: 17
                color: Qt.rgba(Theme.surfaceContainerLowest.r, Theme.surfaceContainerLowest.g, Theme.surfaceContainerLowest.b, 0.92)
                border.width: 1
                border.color: Theme.border

                MediaOrb {
                    id: cRow
                    anchors.centerIn: parent
                    shellRoot: bar.shellRoot
                }
            }
        }

        RowLayout {
            id: rightGroup
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8

            Rectangle {
                visible: activeAppsRow.count > 0
                Layout.preferredHeight: 34
                Layout.preferredWidth: activeAppsLayout.implicitWidth + 16
                radius: 17
                color: Qt.rgba(Theme.surfaceContainerLowest.r, Theme.surfaceContainerLowest.g, Theme.surfaceContainerLowest.b, 0.92)
                border.width: 1
                border.color: Theme.border

                RowLayout {
                    id: activeAppsLayout
                    anchors.centerIn: parent
                    spacing: 5

                    Repeater {
                        id: activeAppsRow
                        model: bar.activeAppList

                        Rectangle {
                            id: appDot
                            required property var modelData
                            readonly property bool isFocused: Hyprland.activeToplevel && Hyprland.activeToplevel.address === modelData.address
                            readonly property string appClass: modelData.appClass || "" 
                            readonly property string iconSource: {
                                if (!appDot.appClass)
                                    return "";
                                const de = DesktopEntries.heuristicLookup(appDot.appClass);
                                if (de && de.icon)
                                    return Quickshell.iconPath(de.icon, true);
                                return Quickshell.iconPath(appDot.appClass, true) || Quickshell.iconPath(appDot.appClass.toLowerCase(), true);
                            }
                            readonly property string appLabel: {
                                const c = (appDot.appClass || modelData.title || "?").trim();
                                return c.length > 0 ? c.charAt(0).toUpperCase() : "?";
                            }

                            Layout.preferredWidth: 24
                            Layout.preferredHeight: 24
                            radius: 12
                            color: isFocused ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.22) : (am.containsMouse ? Theme.surfaceContainerHighest : "transparent")
                            border.width: isFocused ? 1 : 0
                            border.color: Theme.primary

                            IconImage {
                                anchors.centerIn: parent
                                width: 16
                                height: 16
                                smooth: true
                                source: appDot.iconSource
                                visible: appDot.iconSource !== ""
                            }

                            Text {
                                anchors.centerIn: parent
                                visible: appDot.iconSource === ""
                                text: appDot.appLabel
                                font.family: Theme.fontFamily
                                font.pixelSize: 9
                                font.weight: Font.Bold
                                color: appDot.isFocused ? Theme.primary : Theme.fgMuted
                            }

                            MouseArea {
                                id: am
                                anchors.fill: parent
                                z: 5
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: Hyprland.dispatch("focuswindow address:0x" + String(appDot.modelData.address).replace(/^0x/, ""))
                            }
                        }
                    }
                }
            }

            Rectangle {
                visible: trayWrap.implicitWidth > 2
                Layout.preferredHeight: 34
                Layout.preferredWidth: trayWrap.implicitWidth + 16
                radius: 17
                color: Qt.rgba(Theme.surfaceContainerLowest.r, Theme.surfaceContainerLowest.g, Theme.surfaceContainerLowest.b, 0.92)
                border.width: 1
                border.color: Theme.border

                RowLayout {
                    id: trayWrap
                    anchors.centerIn: parent
                    SysTray { hostWindow: bar }
                }
            }

            Rectangle {
                Layout.preferredWidth: 34
                Layout.preferredHeight: 34
                radius: 17
                color: (bar.shellRoot && bar.shellRoot.clipboardOpen)
                    ? Theme.primaryContainer
                    : (clipM.containsMouse ? Theme.surfaceContainerHigh : Qt.rgba(Theme.surfaceContainerLowest.r, Theme.surfaceContainerLowest.g, Theme.surfaceContainerLowest.b, 0.92))
                border.width: 1
                border.color: (bar.shellRoot && bar.shellRoot.clipboardOpen) ? Theme.primary : Theme.border

                Text {
                    anchors.centerIn: parent
                    text: "󰅌"
                    font.family: Theme.fontFamily
                    font.pixelSize: 13
                    color: (bar.shellRoot && bar.shellRoot.clipboardOpen) ? Theme.fgPrimaryContainer : Theme.fg
                }
                MouseArea {
                    id: clipM
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: { if (bar.shellRoot) bar.shellRoot.toggleClipboard(); }
                }
            }

            Rectangle {
                Layout.preferredHeight: 34
                Layout.preferredWidth: ar.implicitWidth + 20
                radius: 17
                color: (bar.shellRoot && bar.shellRoot.audioOpen)
                    ? Theme.primaryContainer
                    : (audM.containsMouse ? Theme.surfaceContainerHigh : Qt.rgba(Theme.surfaceContainerLowest.r, Theme.surfaceContainerLowest.g, Theme.surfaceContainerLowest.b, 0.92))
                border.width: 1
                border.color: (bar.shellRoot && bar.shellRoot.audioOpen) ? Theme.primary : Theme.border

                RowLayout {
                    id: ar
                    anchors.centerIn: parent
                    spacing: 5
                    Text { text: Audio.icon(); font.family: Theme.fontFamily; font.pixelSize: 12; color: Audio.muted ? Theme.error : ((bar.shellRoot && bar.shellRoot.audioOpen) ? Theme.fgPrimaryContainer : Theme.primary) }
                    Text { text: Audio.muted ? "Mute" : Audio.volumePercent + "%"; font.family: Theme.fontFamily; font.pixelSize: 10; font.weight: Font.Medium; color: (bar.shellRoot && bar.shellRoot.audioOpen) ? Theme.fgPrimaryContainer : Theme.fg }
                }
                MouseArea {
                    id: audM
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    cursorShape: Qt.PointingHandCursor
                    onClicked: m => { if (m.button === Qt.RightButton) Audio.toggleMute(); else if (bar.shellRoot) bar.shellRoot.toggleAudioPopup(); }
                    onWheel: w => Audio.adjustVolume(w.angleDelta.y > 0 ? 5 : -5)
                }
            }

            Rectangle {
                Layout.preferredHeight: 34
                Layout.preferredWidth: nr.implicitWidth + 20
                radius: 17
                color: (bar.shellRoot && bar.shellRoot.networkOpen)
                    ? Theme.primaryContainer
                    : (netM.containsMouse ? Theme.surfaceContainerHigh : Qt.rgba(Theme.surfaceContainerLowest.r, Theme.surfaceContainerLowest.g, Theme.surfaceContainerLowest.b, 0.92))
                border.width: 1
                border.color: (bar.shellRoot && bar.shellRoot.networkOpen) ? Theme.primary : Theme.border

                RowLayout {
                    id: nr
                    anchors.centerIn: parent
                    spacing: 5
                    Text { text: Network.icon(); font.family: Theme.fontFamily; font.pixelSize: 12; color: (bar.shellRoot && bar.shellRoot.networkOpen) ? Theme.fgPrimaryContainer : (Network.connected ? Theme.secondary : Theme.fgMuted) }
                    Text { text: Network.connected ? (Network.signalStrength + "%") : "Off"; font.family: Theme.fontFamily; font.pixelSize: 10; font.weight: Font.Medium; color: (bar.shellRoot && bar.shellRoot.networkOpen) ? Theme.fgPrimaryContainer : Theme.fg }
                }
                MouseArea {
                    id: netM
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: { if (bar.shellRoot) bar.shellRoot.toggleNetworkPopup(); }
                }
            }

            Rectangle {
                visible: SystemState.hasBattery
                Layout.preferredHeight: 34
                Layout.preferredWidth: batM.containsMouse ? (batHoverRow.implicitWidth + 20) : 46
                radius: 17
                color: Qt.rgba(Theme.surfaceContainerLowest.r, Theme.surfaceContainerLowest.g, Theme.surfaceContainerLowest.b, 0.92)
                border.width: 1
                border.color: SystemState.lowBattery ? Theme.error : Theme.border

                Behavior on Layout.preferredWidth { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }

                RowLayout {
                    id: batHoverRow
                    anchors.centerIn: parent
                    spacing: 6

                    Item {
                        Layout.preferredWidth: 28
                        Layout.preferredHeight: 14

                        Rectangle {
                            id: batBody
                            anchors.left: parent.left
                            anchors.verticalCenter: parent.verticalCenter
                            width: 24
                            height: 13
                            radius: 3
                            color: "transparent"
                            border.width: 1.5
                            border.color: SystemState.lowBattery ? Theme.error : Theme.fgMuted

                            Rectangle {
                                id: batFill
                                anchors.left: parent.left
                                anchors.top: parent.top
                                anchors.bottom: parent.bottom
                                anchors.margins: 2
                                radius: 1.5
                                width: Math.max(2, (parent.width - 4) * (SystemState.batteryPercent / 100.0))
                                color: SystemState.charging ? "#22c55e" : (SystemState.lowBattery ? Theme.error : Theme.primary)
                            }

                            Text {
                                visible: SystemState.charging
                                anchors.centerIn: parent
                                text: "󱐋"
                                font.family: Theme.fontFamily
                                font.pixelSize: 10
                                font.weight: Font.Bold
                                color: "#facc15"
                            }
                        }

                        Rectangle {
                            anchors.left: batBody.right
                            anchors.leftMargin: 1
                            anchors.verticalCenter: parent.verticalCenter
                            width: 2.5
                            height: 5
                            radius: 1
                            color: SystemState.lowBattery ? Theme.error : Theme.fgMuted
                        }
                    }

                    Text {
                        visible: batM.containsMouse
                        text: SystemState.batteryPercent + "% · ♥ " + SystemState.batteryHealthPercent + "%"
                        font.family: Theme.fontFamily
                        font.pixelSize: 9
                        font.weight: Font.Bold
                        color: Theme.fg
                    }
                }

                MouseArea {
                    id: batM
                    anchors.fill: parent
                    hoverEnabled: true
                }
            }
        }
    }

    Rectangle {
        visible: bar.style === "orpheus"
        anchors.fill: parent
        color: Qt.rgba(Theme.surfaceContainerLowest.r, Theme.surfaceContainerLowest.g, Theme.surfaceContainerLowest.b, 0.92)
        Rectangle { anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom; height: 1; color: Theme.borderStrong }
        RowLayout {
            anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12; spacing: 10
            Text { text: "󰣇"; font.family: Theme.fontFamily; font.pixelSize: 13; color: Theme.primary; MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { if (bar.shellRoot) bar.shellRoot.toggleQuickSettings(); } } }
            Workspaces {}
            Item { Layout.fillWidth: true }
            Text { text: bar.clockTime + "  ·  " + bar.clockDate; font.family: Theme.fontFamily; font.pixelSize: 10; font.weight: Font.Bold; color: Theme.fg; MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { if (bar.shellRoot) bar.shellRoot.toggleSettings(); } } }
            Item { Layout.fillWidth: true }
            SysTray { hostWindow: bar }
            Text { text: Audio.icon() + " " + Audio.volumePercent + "%"; font.family: Theme.fontFamily; font.pixelSize: 10; color: Theme.fg; MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { if (bar.shellRoot) bar.shellRoot.toggleAudioPopup(); } } }
            Text { text: Network.icon(); font.family: Theme.fontFamily; font.pixelSize: 12; color: Theme.secondary; MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { if (bar.shellRoot) bar.shellRoot.toggleNetworkPopup(); } } }
            Text { visible: SystemState.hasBattery; text: SystemState.batteryIcon() + " " + SystemState.batteryPercent + "%"; font.family: Theme.fontFamily; font.pixelSize: 10; color: Theme.primary }
        }
    }

    Rectangle {
        visible: bar.style === "dock"
        anchors.centerIn: parent
        anchors.verticalCenterOffset: 2
        height: 34; width: dockRow.implicitWidth + 24; radius: 17
        color: Qt.rgba(Theme.surfaceContainerLowest.r, Theme.surfaceContainerLowest.g, Theme.surfaceContainerLowest.b, 0.94)
        border.width: 1; border.color: Theme.borderStrong
        RowLayout {
            id: dockRow; anchors.centerIn: parent; spacing: 8
            Text { text: "󰣇"; font.family: Theme.fontFamily; font.pixelSize: 13; color: Theme.primary; MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { if (bar.shellRoot) bar.shellRoot.toggleQuickSettings(); } } }
            Workspaces {}
            Rectangle { width: 1; height: 14; color: Theme.border }
            Text { text: bar.clockTime; font.family: Theme.fontFamily; font.pixelSize: 10; font.weight: Font.Bold; color: Theme.primary; MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { if (bar.shellRoot) bar.shellRoot.toggleSettings(); } } }
            Rectangle { width: 1; height: 14; color: Theme.border }
            Text { text: Audio.icon(); font.family: Theme.fontFamily; font.pixelSize: 12; color: Theme.fg; MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { if (bar.shellRoot) bar.shellRoot.toggleAudioPopup(); } } }
            Text { text: Network.icon(); font.family: Theme.fontFamily; font.pixelSize: 12; color: Theme.secondary; MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { if (bar.shellRoot) bar.shellRoot.toggleNetworkPopup(); } } }
            Text { visible: SystemState.hasBattery; text: SystemState.batteryIcon() + " " + SystemState.batteryPercent + "%"; font.family: Theme.fontFamily; font.pixelSize: 9; color: Theme.fg }
        }
    }

    Item {
        visible: bar.style === "notch"
        anchors.fill: parent
        Rectangle {
            anchors.left: parent.left; anchors.top: parent.top; anchors.leftMargin: 10; anchors.topMargin: 6
            height: 28; width: nwRow.implicitWidth + 16; radius: 14
            color: Qt.rgba(Theme.surfaceContainerLowest.r, Theme.surfaceContainerLowest.g, Theme.surfaceContainerLowest.b, 0.92)
            border.width: 1; border.color: Theme.border
            RowLayout { id: nwRow; anchors.centerIn: parent; spacing: 6; Workspaces {} }
        }
        Rectangle {
            anchors.top: parent.top; anchors.horizontalCenter: parent.horizontalCenter
            height: 32; width: notchRow.implicitWidth + 32
            topLeftRadius: 0; topRightRadius: 0; bottomLeftRadius: 16; bottomRightRadius: 16
            color: Qt.rgba(Theme.surfaceContainerLowest.r, Theme.surfaceContainerLowest.g, Theme.surfaceContainerLowest.b, 0.96)
            border.width: 1; border.color: Theme.borderStrong
            RowLayout {
                id: notchRow; anchors.centerIn: parent; spacing: 8
                Text { text: "󰣇"; font.family: Theme.fontFamily; font.pixelSize: 12; color: Theme.primary }
                Text { text: bar.clockTime; font.family: Theme.fontFamily; font.pixelSize: 11; font.weight: Font.Bold; color: Theme.fg }
            }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { if (bar.shellRoot) bar.shellRoot.toggleQuickSettings(); } }
        }
        Rectangle {
            anchors.right: parent.right; anchors.top: parent.top; anchors.rightMargin: 10; anchors.topMargin: 6
            height: 28; width: nrRow.implicitWidth + 16; radius: 14
            color: Qt.rgba(Theme.surfaceContainerLowest.r, Theme.surfaceContainerLowest.g, Theme.surfaceContainerLowest.b, 0.92)
            border.width: 1; border.color: Theme.border
            RowLayout {
                id: nrRow; anchors.centerIn: parent; spacing: 8
                Text { text: Audio.icon(); font.family: Theme.fontFamily; font.pixelSize: 12; color: Theme.fg; MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { if (bar.shellRoot) bar.shellRoot.toggleAudioPopup(); } } }
                Text { text: Network.icon(); font.family: Theme.fontFamily; font.pixelSize: 12; color: Theme.secondary; MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { if (bar.shellRoot) bar.shellRoot.toggleNetworkPopup(); } } }
                Text { visible: SystemState.hasBattery; text: SystemState.batteryPercent + "%"; font.family: Theme.fontFamily; font.pixelSize: 9; color: Theme.primary }
            }
        }
    }

    Rectangle {
        visible: bar.style === "sidebar"
        anchors.fill: parent
        color: Qt.rgba(Theme.surfaceContainerLowest.r, Theme.surfaceContainerLowest.g, Theme.surfaceContainerLowest.b, 0.94)
        Rectangle { anchors.top: parent.top; anchors.bottom: parent.bottom; anchors.right: parent.right; width: 1; color: Theme.borderStrong }
        ColumnLayout {
            anchors.fill: parent; anchors.topMargin: 12; anchors.bottomMargin: 12; spacing: 10
            Text { Layout.alignment: Qt.AlignHCenter; text: "󰣇"; font.family: Theme.fontFamily; font.pixelSize: 16; color: Theme.primary; MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { if (bar.shellRoot) bar.shellRoot.toggleQuickSettings(); } } }
            Repeater {
                model: [1, 2, 3, 4, 5, 6]
                Rectangle {
                    required property int modelData
                    readonly property bool act: Hyprland.focusedWorkspace && Hyprland.focusedWorkspace.id === modelData
                    Layout.alignment: Qt.AlignHCenter; width: 24; height: act ? 28 : 20; radius: 10
                    color: act ? Theme.primary : Theme.surfaceContainerHigh
                    Text { anchors.centerIn: parent; text: parent.modelData; font.family: Theme.fontFamily; font.pixelSize: 9; font.weight: Font.Bold; color: parent.act ? Theme.fgPrimary : Theme.fgMuted }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Hyprland.dispatch("workspace " + parent.modelData) }
                }
            }
            Item { Layout.fillHeight: true }
            Text { Layout.alignment: Qt.AlignHCenter; text: "󰅌"; font.family: Theme.fontFamily; font.pixelSize: 13; color: Theme.fg; MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { if (bar.shellRoot) bar.shellRoot.toggleClipboard(); } } }
            Text { Layout.alignment: Qt.AlignHCenter; text: Audio.icon(); font.family: Theme.fontFamily; font.pixelSize: 13; color: Theme.primary; MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { if (bar.shellRoot) bar.shellRoot.toggleAudioPopup(); } } }
            Text { Layout.alignment: Qt.AlignHCenter; text: Network.icon(); font.family: Theme.fontFamily; font.pixelSize: 13; color: Theme.secondary; MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { if (bar.shellRoot) bar.shellRoot.toggleNetworkPopup(); } } }
            Text { Layout.alignment: Qt.AlignHCenter; visible: SystemState.hasBattery; text: SystemState.batteryPercent + "%"; font.family: Theme.fontFamily; font.pixelSize: 8; color: Theme.fgMuted }
            Text { Layout.alignment: Qt.AlignHCenter; horizontalAlignment: Text.AlignHCenter; text: bar.clockShort; font.family: Theme.fontFamily; font.pixelSize: 10; font.weight: Font.Bold; color: Theme.primary; MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { if (bar.shellRoot) bar.shellRoot.toggleSettings(); } } }
        }
    }
}
