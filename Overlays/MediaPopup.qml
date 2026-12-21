import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Mpris
import ".."
import "../Services"

PanelWindow {
    id: win

    property var shellRoot: null
    property real phase: 0

    readonly property var activePlayer: {
        const list = Mpris.players ? Mpris.players.values : [];
        let fallback = null;
        for (let i = 0; i < list.length; i++) {
            const p = list[i];
            if (!p) continue;
            const db = (p.dbusName || "").toLowerCase();
            if (db.indexOf(".mpv.") >= 0) continue;
            if (p.playbackState === MprisPlaybackState.Playing) return p;
            if (!fallback) fallback = p;
        }
        return fallback;
    }
    readonly property bool hasMedia: win.activePlayer !== null
    readonly property bool isPlaying: win.hasMedia && win.activePlayer.playbackState === MprisPlaybackState.Playing
    readonly property real pos: win.hasMedia ? (win.activePlayer.position || 0) : 0
    readonly property real len: win.hasMedia ? Math.max(1, win.activePlayer.length || 1) : 1
    readonly property real progress: Math.max(0, Math.min(1, win.pos / win.len))

    visible: win.shellRoot ? win.shellRoot.mediaOpen : false

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "my-shell-media-popup"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    exclusionMode: ExclusionMode.Ignore

    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"

    function close() {
        if (win.shellRoot)
            win.shellRoot.mediaOpen = false;
    }

    function fmt(sec) {
        const s = Math.max(0, Math.floor(sec));
        const m = Math.floor(s / 60);
        const r = s % 60;
        return m + ":" + (r < 10 ? "0" : "") + r;
    }

    onVisibleChanged: {
        if (win.visible)
            keyCatch.forceActiveFocus();
    }

    Timer {
        interval: 85
        running: win.visible && win.isPlaying
        repeat: true
        onTriggered: win.phase += 0.42
    }

    Item {
        id: keyCatch
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: win.close()
    }

    MouseArea {
        anchors.fill: parent
        onClicked: win.close()
    }

    Rectangle {
        anchors.top: parent.top
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.topMargin: 52
        width: 390
        height: 236
        radius: 18
        color: Qt.rgba(Theme.surfaceContainerLowest.r, Theme.surfaceContainerLowest.g, Theme.surfaceContainerLowest.b, 0.97)
        border.width: 1
        border.color: win.isPlaying ? Theme.primary : Theme.borderStrong

        scale: win.visible ? 1.0 : 0.92
        opacity: win.visible ? 1.0 : 0.0
        Behavior on scale { NumberAnimation { duration: 190; easing.type: Easing.OutBack } }
        Behavior on opacity { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

        MouseArea { anchors.fill: parent }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 20
            spacing: 12

            RowLayout {
                Layout.fillWidth: true
                spacing: 10

                Rectangle {
                    width: 40; height: 40; radius: 8
                    color: Theme.surfaceContainerHigh
                    clip: true
                    Image {
                        anchors.fill: parent
                        fillMode: Image.PreserveAspectCrop
                        source: win.hasMedia ? (win.activePlayer.trackArtUrl || "") : ""
                        visible: win.hasMedia && (win.activePlayer.trackArtUrl || "") !== ""
                    }
                    Text {
                        anchors.centerIn: parent
                        visible: !win.hasMedia || (win.activePlayer.trackArtUrl || "") === ""
                        text: "󰎈"
                        font.family: Theme.fontFamily
                        font.pixelSize: 18
                        color: Theme.primary
                    }
                }

                Column {
                    Layout.fillWidth: true
                    spacing: 2
                    Text {
                        width: parent.width
                        elide: Text.ElideRight
                        text: win.hasMedia ? (win.activePlayer.trackTitle || "Playing media") : "No media playing"
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                        font.weight: Font.Bold
                        color: Theme.fg
                    }
                    Text {
                        width: parent.width
                        elide: Text.ElideRight
                        text: win.hasMedia ? (win.activePlayer.trackArtist || win.activePlayer.identity || "") : ""
                        font.family: Theme.fontFamily
                        font.pixelSize: 10
                        color: Theme.fgMuted
                    }
                }
            }

            Row {
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredHeight: 42
                spacing: 4

                Repeater {
                    model: 24
                    Rectangle {
                        required property int index
                        readonly property real env: Math.sin((index / 23.0) * Math.PI)
                        width: 4
                        radius: 2
                        height: win.isPlaying
                            ? Math.max(5, 6 + 34 * env * Math.abs(Math.sin(win.phase + index * 0.55)))
                            : 5
                        anchors.verticalCenter: parent.verticalCenter
                        color: win.isPlaying ? (index % 3 === 0 ? Theme.primary : Theme.fg) : Theme.fgMuted
                        opacity: win.isPlaying ? 0.92 : 0.35
                        Behavior on height { NumberAnimation { duration: 75; easing.type: Easing.OutCubic } }
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 4
                Rectangle {
                    Layout.fillWidth: true
                    height: 4
                    radius: 2
                    color: Theme.surfaceContainerHighest
                    Rectangle {
                        width: parent.width * win.progress
                        height: parent.height
                        radius: 2
                        color: Theme.primary
                    }
                }
                RowLayout {
                    Layout.fillWidth: true
                    Text { text: win.fmt(win.pos); font.family: Theme.fontFamily; font.pixelSize: 9; color: Theme.fgMuted; Layout.fillWidth: true }
                    Text { text: win.fmt(win.len); font.family: Theme.fontFamily; font.pixelSize: 9; color: Theme.fgMuted }
                }
            }

            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                spacing: 14

                Rectangle {
                    width: 34; height: 34; radius: 17
                    color: vm.containsMouse ? Theme.surfaceContainerHighest : Theme.surfaceContainer
                    border.width: 1; border.color: Theme.border
                    Text { anchors.centerIn: parent; text: Audio.icon(); font.family: Theme.fontFamily; font.pixelSize: 13; color: Audio.muted ? Theme.error : Theme.fg }
                    MouseArea { id: vm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Audio.toggleMute() }
                }

                Rectangle {
                    width: 34; height: 34; radius: 17
                    color: pm.containsMouse ? Theme.surfaceContainerHighest : Theme.surfaceContainer
                    border.width: 1; border.color: Theme.border
                    Text { anchors.centerIn: parent; text: "󰒮"; font.family: Theme.fontFamily; font.pixelSize: 14; color: Theme.fg }
                    MouseArea { id: pm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { if (win.activePlayer) win.activePlayer.previous(); } }
                }

                Rectangle {
                    width: 48; height: 48; radius: 24
                    color: Theme.primaryContainer
                    border.width: 2; border.color: Theme.primary
                    scale: plm.containsMouse ? 1.08 : 1.0
                    Behavior on scale { NumberAnimation { duration: 120 } }
                    Text { anchors.centerIn: parent; text: win.isPlaying ? "󰏤" : "󰐊"; font.family: Theme.fontFamily; font.pixelSize: 20; color: Theme.fgPrimaryContainer }
                    MouseArea { id: plm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { if (win.activePlayer) win.activePlayer.togglePlaying(); } }
                }

                Rectangle {
                    width: 34; height: 34; radius: 17
                    color: nm.containsMouse ? Theme.surfaceContainerHighest : Theme.surfaceContainer
                    border.width: 1; border.color: Theme.border
                    Text { anchors.centerIn: parent; text: "󰒭"; font.family: Theme.fontFamily; font.pixelSize: 14; color: Theme.fg }
                    MouseArea { id: nm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { if (win.activePlayer) win.activePlayer.next(); } }
                }

                Rectangle {
                    width: 34; height: 34; radius: 17
                    color: cm.containsMouse ? Theme.errorContainer : Theme.surfaceContainer
                    border.width: 1; border.color: Theme.border
                    Text { anchors.centerIn: parent; text: "󰅖"; font.family: Theme.fontFamily; font.pixelSize: 13; color: cm.containsMouse ? Theme.fgErrorContainer : Theme.fgMuted }
                    MouseArea { id: cm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: win.close() }
                }
            }
        }
    }
}
