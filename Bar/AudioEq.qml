import QtQuick
import Quickshell.Services.Mpris
import ".."
import "../Services"

Item {
    id: eq

    property var shellRoot: null
    implicitWidth: 34
    implicitHeight: 24

    readonly property var activePlayer: {
        const list = Mpris.players ? Mpris.players.values : [];
        for (let i = 0; i < list.length; i++) {
            const p = list[i];
            if (!p) continue;
            const db = (p.dbusName || "").toLowerCase();
            if (db.indexOf(".mpv.") >= 0) continue;
            if (p.playbackState === MprisPlaybackState.Playing)
                return p;
        }
        return null;
    }
    readonly property bool isPlaying: eq.activePlayer !== null && !SystemState.onBattery
    readonly property bool isOpen: !!(eq.shellRoot && eq.shellRoot.eqOpen)
    property real phase: 0

    Timer {
        interval: 80
        running: eq.isPlaying
        repeat: true
        onTriggered: eq.phase += 0.45
    }

    Row {
        anchors.centerIn: parent
        spacing: 2.5

        Repeater {
            model: 6

            Rectangle {
                required property int index
                width: 3
                radius: 1.5
                height: eq.isPlaying
                    ? Math.max(4, Math.min(18, 5 + 12 * Math.abs(Math.sin(eq.phase + index * 0.85))))
                    : (index % 2 === 0 ? 5 : 8)
                anchors.verticalCenter: parent.verticalCenter
                color: (eq.isPlaying || eq.isOpen)
                    ? (index % 2 === 0 ? Theme.primary : Theme.secondary)
                    : Theme.fgMuted
                opacity: (eq.isPlaying || eq.isOpen) ? 0.95 : 0.55

                Behavior on height {
                    NumberAnimation { duration: 75; easing.type: Easing.OutCubic }
                }
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            if (eq.shellRoot)
                eq.shellRoot.toggleEqPopup();
        }
    }
}
