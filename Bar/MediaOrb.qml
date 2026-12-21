import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Mpris
import ".."
import "../Services"

Item {
    id: orb

    property var shellRoot: null

    function isWallpaperPlayer(p) {
        if (!p) return true;
        const db = (p.dbusName || "").toLowerCase();
        const id = (p.identity || "").toLowerCase();
        if (db.indexOf(".mpv.") >= 0 || id === "mpv")
            return true;
        return false;
    }

    readonly property var activePlayer: {
        const list = Mpris.players ? Mpris.players.values : [];
        let fallback = null;
        for (let i = 0; i < list.length; i++) {
            const p = list[i];
            if (!p || orb.isWallpaperPlayer(p))
                continue;
            if (p.playbackState === MprisPlaybackState.Playing)
                return p;
            if (!fallback)
                fallback = p;
        }
        return fallback;
    }
    readonly property bool hasMedia: orb.activePlayer !== null
    readonly property bool isPlaying: orb.hasMedia && orb.activePlayer.playbackState === MprisPlaybackState.Playing
    readonly property string artUrl: orb.hasMedia ? (orb.activePlayer.trackArtUrl || "") : ""
    readonly property string trackTitle: orb.hasMedia ? (orb.activePlayer.trackTitle || "Playing media") : "No media"
    readonly property string trackArtist: orb.hasMedia ? (orb.activePlayer.trackArtist || "") : ""

    implicitWidth: contentRow.implicitWidth + 6
    implicitHeight: 30

    RowLayout {
        id: contentRow
        anchors.centerIn: parent
        spacing: 7

        Item {
            Layout.preferredWidth: 26
            Layout.preferredHeight: 26

            Rectangle {
                anchors.centerIn: parent
                width: 26
                height: 26
                radius: 13
                color: "transparent"
                border.width: 1.5
                border.color: orb.isPlaying ? Theme.primary : Theme.borderStrong
                opacity: orb.isPlaying ? 0.9 : 0.45

                SequentialAnimation on scale {
                    running: orb.isPlaying
                    loops: Animation.Infinite
                    NumberAnimation { to: 1.12; duration: 700; easing.type: Easing.InOutSine }
                    NumberAnimation { to: 1.0; duration: 700; easing.type: Easing.InOutSine }
                }
            }

            Rectangle {
                anchors.centerIn: parent
                width: 20
                height: 20
                radius: 10
                color: Theme.surfaceContainerHigh
                clip: true

                Image {
                    anchors.fill: parent
                    source: orb.artUrl
                    fillMode: Image.PreserveAspectCrop
                    visible: orb.artUrl !== ""
                }

                Text {
                    anchors.centerIn: parent
                    visible: orb.artUrl === ""
                    text: orb.isPlaying ? "󰎈" : "󰝛"
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                    color: orb.isPlaying ? Theme.primary : Theme.fgMuted
                }
            }
        }

        Column {
            visible: orb.hasMedia
            spacing: 0
            Text {
                width: Math.min(180, implicitWidth)
                elide: Text.ElideRight
                text: orb.trackTitle
                font.family: Theme.fontFamily
                font.pixelSize: 9
                font.weight: Font.Bold
                color: Theme.fg
            }
            Text {
                visible: orb.trackArtist !== ""
                width: Math.min(180, implicitWidth)
                elide: Text.ElideRight
                text: orb.trackArtist
                font.family: Theme.fontFamily
                font.pixelSize: 8
                color: Theme.fgMuted
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            if (orb.shellRoot)
                orb.shellRoot.toggleMediaPopup();
        }
    }
}
