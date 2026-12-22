import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import ".."
import "../Services"

PanelWindow {
    id: win

    property var shellRoot: null
    property bool btOn: false
    property bool scanning: false
    property var devices: []
    property string statusMsg: ""

    visible: win.shellRoot ? win.shellRoot.btOpen : false

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "my-shell-bluetooth"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    exclusionMode: ExclusionMode.Ignore

    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"

    function close() {
        win.statusMsg = "";
        if (win.shellRoot)
            win.shellRoot.btOpen = false;
    }

    function refresh() {
        if (!stateProc.running)
            stateProc.running = true;
    }

    function togglePower() {
        const next = !win.btOn;
        win.btOn = next;
        actionProc.command = ["bluetoothctl", "power", next ? "on" : "off"];
        actionProc.running = false;
        actionProc.running = true;
        rescanTimer.restart();
    }

    function startScan() {
        if (win.scanning || !win.btOn)
            return;
        win.scanning = true;
        win.statusMsg = "Scanning...";
        scanProc.running = true;
    }

    function connectOrDisconnect(mac, connected, name) {
        win.statusMsg = (connected ? "Disconnecting " : "Connecting ") + name + "...";
        actionProc.command = ["bluetoothctl", connected ? "disconnect" : "connect", mac];
        actionProc.running = false;
        actionProc.running = true;
        rescanTimer.restart();
    }

    onVisibleChanged: {
        if (win.visible) {
            win.refresh();
            keyCatch.forceActiveFocus();
        }
    }

    Timer {
        id: rescanTimer
        interval: 1400
        onTriggered: win.refresh()
    }

    Process {
        id: stateProc
        command: [
            "sh", "-c",
            "bluetoothctl show 2>/dev/null | grep -q 'Powered: yes' && echo POWER:1 || echo POWER:0; bluetoothctl devices Paired 2>/dev/null | while read -r _ mac name; do c=$(bluetoothctl info \"$mac\" 2>/dev/null | grep -q 'Connected: yes' && echo 1 || echo 0); echo \"DEV:$mac:$c:$name\"; done"
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n");
                const list = [];
                for (let i = 0; i < lines.length; i++) {
                    const l = lines[i].trim();
                    if (l === "POWER:1") win.btOn = true;
                    else if (l === "POWER:0") win.btOn = false;
                    else if (l.indexOf("DEV:") === 0) {
                        const rest = l.slice(4);
                        const p1 = rest.indexOf(":");
                        const p2 = rest.indexOf(":", p1 + 1);
                        if (p1 > 0 && p2 > p1) {
                            list.push({
                                mac: rest.slice(0, p1),
                                connected: rest.slice(p1 + 1, p2) === "1",
                                name: rest.slice(p2 + 1) || "Device"
                            });
                        }
                    }
                }
                list.sort((a, b) => (a.connected === b.connected ? 0 : (a.connected ? -1 : 1)));
                win.devices = list;
            }
        }
    }

    Process {
        id: scanProc
        command: ["sh", "-c", "timeout 4 bluetoothctl scan on >/dev/null 2>&1 || true"]
        onExited: {
            win.scanning = false;
            win.statusMsg = "";
            win.refresh();
        }
    }

    Process {
        id: actionProc
        onExited: (code, status) => {
            win.statusMsg = code === 0 ? "" : "Action failed";
            rescanTimer.restart();
        }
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
        anchors.right: parent.right
        anchors.topMargin: 50
        anchors.rightMargin: 10
        width: 330
        height: Math.min(420, popCol.implicitHeight + 28)
        radius: Theme.radiusXl
        color: Qt.rgba(Theme.surfaceContainerLowest.r, Theme.surfaceContainerLowest.g, Theme.surfaceContainerLowest.b, 0.97)
        border.width: 1
        border.color: Theme.borderStrong
        clip: true

        MouseArea { anchors.fill: parent }

        ColumnLayout {
            id: popCol
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: 14
            spacing: 10

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Text {
                    text: (win.btOn ? "󰂯" : "󰂲") + "  Bluetooth"
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeMd
                    font.weight: Font.Bold
                    color: win.btOn ? Theme.primary : Theme.fgMuted
                    Layout.fillWidth: true
                }

                Rectangle {
                    implicitWidth: 28; implicitHeight: 26; radius: 13
                    color: sm.containsMouse ? Theme.surfaceContainerHighest : Theme.surfaceContainerHigh
                    Text { anchors.centerIn: parent; text: win.scanning ? "󰑓" : "󰑐"; font.family: Theme.fontFamily; font.pixelSize: 13; color: Theme.fg }
                    MouseArea { id: sm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: win.startScan() }
                }

                Rectangle {
                    implicitWidth: 44; implicitHeight: 24; radius: 12
                    color: win.btOn ? Theme.primary : Theme.surfaceContainerHighest
                    border.width: 1; border.color: win.btOn ? Theme.primary : Theme.border
                    Rectangle {
                        width: 18; height: 18; radius: 9; y: 3
                        x: win.btOn ? 23 : 3
                        color: win.btOn ? Theme.fgPrimary : Theme.fgMuted
                        Behavior on x { NumberAnimation { duration: 120 } }
                    }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: win.togglePower() }
                }
            }

            Text {
                visible: win.statusMsg !== ""
                text: win.statusMsg
                font.family: Theme.fontFamily
                font.pixelSize: 9
                color: Theme.secondary
            }

            Rectangle { Layout.fillWidth: true; height: 1; color: Theme.border }

            Text {
                visible: win.devices.length === 0
                text: win.btOn ? "No paired devices found" : "Bluetooth is turned off"
                font.family: Theme.fontFamily
                font.pixelSize: 10
                color: Theme.fgMuted
                Layout.alignment: Qt.AlignHCenter
            }

            ListView {
                id: devList
                visible: win.devices.length > 0
                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(240, win.devices.length * 44)
                clip: true
                spacing: 6
                model: win.devices

                delegate: Rectangle {
                    id: devRow
                    required property var modelData
                    width: devList.width
                    height: 38
                    radius: Theme.radiusMd
                    color: devRow.modelData.connected ? Theme.primaryContainer : (dm.containsMouse ? Theme.surfaceContainerHighest : Theme.surfaceContainerLow)
                    border.width: 1
                    border.color: devRow.modelData.connected ? Theme.primary : Theme.border

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 8

                        Text {
                            text: devRow.modelData.connected ? "󰂱" : "󰂯"
                            font.family: Theme.fontFamily
                            font.pixelSize: 13
                            color: devRow.modelData.connected ? Theme.fgPrimaryContainer : Theme.fgMuted
                        }
                        Text {
                            text: devRow.modelData.name
                            font.family: Theme.fontFamily
                            font.pixelSize: 10
                            font.weight: devRow.modelData.connected ? Font.Bold : Font.Normal
                            color: devRow.modelData.connected ? Theme.fgPrimaryContainer : Theme.fg
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                        }
                        Text {
                            text: devRow.modelData.connected ? "Connected" : "Connect"
                            font.family: Theme.fontFamily
                            font.pixelSize: 9
                            color: devRow.modelData.connected ? Theme.primary : Theme.fgMuted
                        }
                    }

                    MouseArea {
                        id: dm
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: win.connectOrDisconnect(devRow.modelData.mac, devRow.modelData.connected, devRow.modelData.name)
                    }
                }
            }
        }
    }
}
