import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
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
    property string clockShort: ""
    property string clockDate: ""

    function updateClock() {
        const now = new Date();
        clockTime = Qt.formatDateTime(now, Config.clock24h ? "HH:mm" : "hh:mm AP");
        clockShort = Qt.formatDateTime(now, "HH\nmm");
        clockDate = Qt.formatDateTime(now, "ddd d MMM");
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

        Rectangle {
            id: leftIsland
            anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter
            height: 34; width: lRow.implicitWidth + 16; radius: height / 2
            color: Qt.rgba(Theme.surfaceContainerLowest.r, Theme.surfaceContainerLowest.g, Theme.surfaceContainerLowest.b, 0.9)
            border.width: 1; border.color: Theme.border
            RowLayout {
                id: lRow; anchors.centerIn: parent; spacing: 6
                Rectangle {
                    Layout.preferredWidth: 24; Layout.preferredHeight: 24; radius: 12
                    color: qm.containsMouse ? Theme.primaryContainer : Theme.surfaceContainerHigh
                    Text { anchors.centerIn: parent; text: "󰣇"; font.family: Theme.fontFamily; font.pixelSize: 13; color: qm.containsMouse ? Theme.fgPrimaryContainer : Theme.primary }
                    MouseArea { id: qm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { if (bar.shellRoot) bar.shellRoot.toggleQuickSettings(); } }
                }
                Rectangle { Layout.preferredWidth: 1; Layout.preferredHeight: 14; color: Theme.border }
                Workspaces {}
            }
        }

        Rectangle {
            anchors.centerIn: parent
            height: 34; width: Math.min(Math.max(cRow.implicitWidth + 28, 170), parent.width - leftIsland.width - rightIsland.width - 28); radius: height / 2
            color: Qt.rgba(Theme.surfaceContainerLowest.r, Theme.surfaceContainerLowest.g, Theme.surfaceContainerLowest.b, 0.9)
            border.width: 1; border.color: cm.containsMouse ? Theme.primary : Theme.border
            RowLayout {
                id: cRow; anchors.centerIn: parent; spacing: 8
                Text { text: bar.clockTime; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSizeSm; font.weight: Font.Bold; color: Theme.primary }
                Rectangle { Layout.preferredWidth: 4; Layout.preferredHeight: 4; radius: 2; color: Theme.secondary }
                Text { elide: Text.ElideRight; Layout.maximumWidth: 240; text: (Hyprland.activeToplevel && Hyprland.activeToplevel.title) ? Hyprland.activeToplevel.title : bar.clockDate; font.family: Theme.fontFamily; font.pixelSize: Theme.fontSizeXs; color: Theme.fg }
            }
            MouseArea { id: cm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { if (bar.shellRoot) bar.shellRoot.toggleSettings(); } }
        }

        Rectangle {
            id: rightIsland
            anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
            height: 34; width: rRow.implicitWidth + 16; radius: height / 2
            color: Qt.rgba(Theme.surfaceContainerLowest.r, Theme.surfaceContainerLowest.g, Theme.surfaceContainerLowest.b, 0.9)
            border.width: 1; border.color: Theme.border
            RowLayout {
                id: rRow; anchors.centerIn: parent; spacing: 6
                SysTray { hostWindow: bar }
                Rectangle {
                    Layout.preferredWidth: 24; Layout.preferredHeight: 24; radius: 12; color: Theme.surfaceContainer
                    Text { anchors.centerIn: parent; text: "󰅌"; font.family: Theme.fontFamily; font.pixelSize: 12; color: Theme.fg }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { if (bar.shellRoot) bar.shellRoot.toggleClipboard(); } }
                }
                Rectangle {
                    Layout.preferredHeight: 24; Layout.preferredWidth: ar.implicitWidth + 12; radius: 12; color: Theme.surfaceContainer
                    RowLayout { id: ar; anchors.centerIn: parent; spacing: 4; Text { text: Audio.icon(); font.family: Theme.fontFamily; font.pixelSize: 12; color: Audio.muted ? Theme.error : Theme.primary } Text { text: Audio.muted ? "Mute" : Audio.volumePercent + "%"; font.family: Theme.fontFamily; font.pixelSize: 9; color: Theme.fg } }
                    MouseArea { anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.RightButton; cursorShape: Qt.PointingHandCursor; onClicked: m => { if (m.button === Qt.RightButton) Audio.toggleMute(); else if (bar.shellRoot) bar.shellRoot.toggleAudioPopup(); } onWheel: w => Audio.adjustVolume(w.angleDelta.y > 0 ? 5 : -5) }
                }
                Rectangle {
                    Layout.preferredHeight: 24; Layout.preferredWidth: nr.implicitWidth + 12; radius: 12; color: Theme.surfaceContainer
                    RowLayout { id: nr; anchors.centerIn: parent; spacing: 4; Text { text: Network.icon(); font.family: Theme.fontFamily; font.pixelSize: 12; color: Network.connected ? Theme.secondary : Theme.fgMuted } Text { text: Network.connected ? (Network.signalStrength + "%") : "Off"; font.family: Theme.fontFamily; font.pixelSize: 9; color: Theme.fg } }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { if (bar.shellRoot) bar.shellRoot.toggleNetworkPopup(); } }
                }
                Rectangle {
                    visible: SystemState.hasBattery; Layout.preferredHeight: 24; Layout.preferredWidth: br.implicitWidth + 12; radius: 12; color: Theme.surfaceContainer
                    RowLayout { id: br; anchors.centerIn: parent; spacing: 4; Text { text: SystemState.batteryIcon(); font.family: Theme.fontFamily; font.pixelSize: 12; color: SystemState.lowBattery ? Theme.error : Theme.primary } Text { text: SystemState.batteryPercent + "%"; font.family: Theme.fontFamily; font.pixelSize: 9; color: Theme.fg } }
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
