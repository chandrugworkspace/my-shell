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

    function removeEntry(entry) {
        if (!entry)
            return false;
        const copy = [];
        let found = false;
        for (let i = 0; i < root.activeList.length; i++) {
            if (root.activeList[i] === entry)
                found = true;
            else
                copy.push(root.activeList[i]);
        }
        if (found)
            root.activeList = copy;
        return found;
    }

    function dismiss(entry) {
        if (!entry)
            return;
        root.removeEntry(entry);
        if (entry.alreadyClosed)
            return;
        entry.alreadyClosed = true;
        const n = entry.notif;
        entry.notif = null;
        if (n) {
            try {
                n.tracked = false;
                n.dismiss();
            } catch (e) {
            }
        }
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
                alreadyClosed: false,
                summary: n.summary || "Notification",
                body: n.body || "",
                appName: n.appName || "",
                urgency: n.urgency
            };
            n.closed.connect(() => {
                entry.alreadyClosed = true;
                entry.notif = null;
                root.removeEntry(entry);
            });
            const copy = root.activeList.slice();
            copy.unshift(entry);
            if (copy.length > 5) {
                const dropped = copy.pop();
                if (dropped && !dropped.alreadyClosed) {
                    dropped.alreadyClosed = true;
                    const dn = dropped.notif;
                    dropped.notif = null;
                    if (dn) {
                        try {
                            dn.tracked = false;
                        } catch (e) {
                        }
                    }
                }
            }
            root.activeList = copy;
            root.playSound(false);
        }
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

        implicitWidth: 356
        implicitHeight: Math.max(80, stackCol.implicitHeight + 12)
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
                    property bool dismissed: false

                    Layout.fillWidth: true
                    implicitHeight: cardCol.implicitHeight + 22
                    radius: Theme.radiusLg
                    color: Qt.rgba(Theme.surfaceContainerLowest.r, Theme.surfaceContainerLowest.g, Theme.surfaceContainerLowest.b, 0.98)
                    border.width: 1
                    border.color: critical ? Theme.error : Theme.borderStrong

                    Timer {
                        id: dismissTimer
                        interval: Config.notificationTimeout
                        running: !card.critical && !card.dismissed && !card.modelData.alreadyClosed
                        onTriggered: {
                            card.dismissed = true;
                            root.dismiss(card.modelData);
                        }
                    }

                    Rectangle {
                        anchors.left: parent.left
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        anchors.margins: 9
                        width: 4
                        radius: 2
                        color: card.critical ? Theme.error : Theme.primary
                    }

                    ColumnLayout {
                        id: cardCol
                        anchors.top: parent.top
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.topMargin: 11
                        anchors.leftMargin: 22
                        anchors.rightMargin: 12
                        spacing: 4

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6

                            Text {
                                text: card.modelData.appName || "System"
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeXs
                                font.weight: Font.Bold
                                color: card.critical ? Theme.error : Theme.primary
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                            }

                            Rectangle {
                                id: closeBtn
                                z: 10
                                Layout.preferredWidth: 24
                                Layout.preferredHeight: 24
                                radius: 12
                                color: closeMouse.containsMouse ? Theme.errorContainer : Theme.surfaceContainerHigh
                                border.width: 1
                                border.color: closeMouse.containsMouse ? Theme.error : Theme.border

                                Text {
                                    anchors.centerIn: parent
                                    text: "󰅖"
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 12
                                    font.weight: Font.Bold
                                    color: closeMouse.containsMouse ? Theme.fgErrorContainer : Theme.fg
                                }

                                MouseArea {
                                    id: closeMouse
                                    anchors.fill: parent
                                    z: 11
                                    hoverEnabled: true
                                    acceptedButtons: Qt.LeftButton
                                    propagateComposedEvents: false
                                    preventStealing: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: mouse => {
                                        mouse.accepted = true;
                                        card.dismissed = true;
                                        dismissTimer.stop();
                                        root.dismiss(card.modelData);
                                    }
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
