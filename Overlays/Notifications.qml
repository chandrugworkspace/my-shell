import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Notifications
import ".."
import "../Services"

Item {
    id: root

    property var shellRoot: null

    property var activeList: []
    property real lastSoundMs: 0

    function playSound(force) {
        if (!force && !Config.notificationSoundEnabled)
            return;
        const p = (Config.notificationSoundPath || "").trim();
        if (!p)
            return;
        const now = Date.now();
        if (!force && (now - root.lastSoundMs) < 400)
            return;
        root.lastSoundMs = now;
        soundProc.command = [
            "sh", "-c",
            "if [ -f \"$1\" ]; then if command -v pw-play >/dev/null 2>&1; then pw-play \"$1\"; elif command -v paplay >/dev/null 2>&1; then paplay \"$1\"; elif command -v ffplay >/dev/null 2>&1; then ffplay -nodisp -autoexit -loglevel quiet \"$1\"; fi; fi",
            "--", p
        ];
        soundProc.running = false;
        soundProc.running = true;
    }

    function playTestSound() {
        root.playSound(true);
    }

    Process {
        id: soundProc
    }

    NotificationServer {
        id: server
        bodySupported: true
        actionsSupported: true
        keepOnReload: false

        onNotification: n => {
            if (root.shellRoot && root.shellRoot.dndEnabled)
                return;
            n.tracked = true;
            const entry = {
                notif: n,
                summary: n.summary || "Notification",
                body: n.body || "",
                appName: n.appName || "",
                urgency: n.urgency
            };
            const copy = root.activeList.slice();
            copy.unshift(entry);
            if (copy.length > 5)
                copy.pop();
            root.activeList = copy;
            root.playSound(false);
        }
    }

    function dismiss(entry) {
        if (entry && entry.notif)
            entry.notif.dismiss();
        const copy = [];
        for (let i = 0; i < root.activeList.length; i++) {
            if (root.activeList[i] !== entry)
                copy.push(root.activeList[i]);
        }
        root.activeList = copy;
    }

    PanelWindow {
        id: win
        visible: root.activeList.length > 0

        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "my-shell-notifications"
        exclusionMode: ExclusionMode.Ignore

        anchors {
            top: true
            right: true
        }
        margins {
            top: Config.barHeight + 10
            right: 12
        }

        implicitWidth: 340
        implicitHeight: Math.max(80, stackCol.implicitHeight + 8)
        color: "transparent"

        ColumnLayout {
            id: stackCol
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            spacing: 8

            Repeater {
                model: root.activeList

                Rectangle {
                    id: card
                    required property var modelData
                    readonly property bool critical: modelData.urgency === NotificationUrgency.Critical

                    Layout.fillWidth: true
                    implicitHeight: cardCol.implicitHeight + 20
                    radius: Theme.radiusLg
                    color: Qt.rgba(Theme.surfaceContainerLowest.r, Theme.surfaceContainerLowest.g, Theme.surfaceContainerLowest.b, 0.94)
                    border.width: 1
                    border.color: critical ? Theme.error : Theme.borderStrong

                    Timer {
                        interval: Config.notificationTimeout
                        running: !card.critical
                        onTriggered: root.dismiss(card.modelData)
                    }

                    Rectangle {
                        anchors.left: parent.left
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        anchors.margins: 8
                        width: 3
                        radius: 2
                        color: card.critical ? Theme.error : Theme.primary
                    }

                    ColumnLayout {
                        id: cardCol
                        anchors.top: parent.top
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.topMargin: 10
                        anchors.leftMargin: 20
                        anchors.rightMargin: 12
                        spacing: 3

                        RowLayout {
                            Layout.fillWidth: true
                            Text {
                                text: card.modelData.appName || "System"
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeXs
                                color: card.critical ? Theme.error : Theme.primary
                                Layout.fillWidth: true
                            }
                            Text {
                                text: "󰅖"
                                font.family: Theme.fontFamily
                                font.pixelSize: 12
                                color: Theme.fgMuted
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.dismiss(card.modelData)
                                }
                            }
                        }

                        Text {
                            Layout.fillWidth: true
                            text: card.modelData.summary
                            wrapMode: Text.Wrap
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeSm
                            font.weight: Font.Bold
                            color: Theme.fg
                        }

                        Text {
                            Layout.fillWidth: true
                            visible: card.modelData.body !== ""
                            text: card.modelData.body
                            wrapMode: Text.Wrap
                            maximumLineCount: 3
                            elide: Text.ElideRight
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeXs
                            color: Theme.fgMuted
                        }
                    }
                }
            }
        }
    }
}
