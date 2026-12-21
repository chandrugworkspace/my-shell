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
    property var networks: []
    property bool scanning: false
    property string passwordSsid: ""
    property string statusMsg: ""

    visible: win.shellRoot ? win.shellRoot.networkOpen : false

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "my-shell-network"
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
        win.passwordSsid = "";
        win.statusMsg = "";
        if (win.shellRoot)
            win.shellRoot.networkOpen = false;
    }

    function scan() {
        if (scanProc.running)
            return;
        win.scanning = true;
        win.statusMsg = "";
        scanProc.running = true;
    }

    function connectTo(ssid, security, password) {
        if (!ssid)
            return;
        win.statusMsg = "Connecting to " + ssid + "...";
        if (password && password.length > 0) {
            connectProc.command = ["nmcli", "dev", "wifi", "connect", ssid, "password", password];
        } else {
            connectProc.command = ["nmcli", "dev", "wifi", "connect", ssid];
        }
        connectProc.running = true;
    }

    function signalIcon(sig) {
        if (sig >= 75) return "󰤨";
        if (sig >= 50) return "󰤥";
        if (sig >= 25) return "󰤢";
        return "󰤟";
    }

    onVisibleChanged: {
        if (win.visible) {
            Network.refresh();
            win.scan();
            keyCatch.forceActiveFocus();
        } else {
            win.passwordSsid = "";
            win.statusMsg = "";
        }
    }

    Process {
        id: scanProc
        command: ["nmcli", "-t", "-f", "SSID,SIGNAL,SECURITY,IN-USE", "dev", "wifi", "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n");
                const seen = {};
                const list = [];
                for (let i = 0; i < lines.length; i++) {
                    const line = lines[i].trim();
                    if (!line)
                        continue;
                    const parts = line.split(":");
                    if (parts.length < 4)
                        continue;
                    const inUse = parts[parts.length - 1] === "*";
                    const sec = parts[parts.length - 2];
                    const sig = parseInt(parts[parts.length - 3], 10) || 0;
                    const ssid = parts.slice(0, parts.length - 3).join(":").trim();
                    if (!ssid)
                        continue;
                    if (seen[ssid] && !inUse)
                        continue;
                    seen[ssid] = true;
                    list.push({
                        ssid: ssid,
                        signal: sig,
                        security: sec,
                        inUse: inUse,
                        secured: sec !== "" && sec !== "--"
                    });
                }
                list.sort((a, b) => {
                    if (a.inUse !== b.inUse) return a.inUse ? -1 : 1;
                    return b.signal - a.signal;
                });
                win.networks = list;
                win.scanning = false;
            }
        }
        onExited: win.scanning = false
    }

    Process {
        id: connectProc
        stderr: StdioCollector {
            onStreamFinished: {
                const err = text.trim();
                if (err)
                    win.statusMsg = err.split("\n")[0];
            }
        }
        onExited: (code, status) => {
            if (code === 0) {
                win.passwordSsid = "";
                win.statusMsg = "Connected";
                Network.refresh();
                win.scan();
            } else if (!win.statusMsg || win.statusMsg.indexOf("Connecting") === 0) {
                win.statusMsg = "Failed — check password";
            }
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
        width: 340
        height: Math.min(460, popCol.implicitHeight + 28)
        radius: Theme.radiusXl
        color: Qt.rgba(Theme.surfaceContainerLowest.r, Theme.surfaceContainerLowest.g, Theme.surfaceContainerLowest.b, 0.96)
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
                    text: Network.icon() + "  Wi-Fi"
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeMd
                    font.weight: Font.Bold
                    color: Theme.primary
                    Layout.fillWidth: true
                }

                Rectangle {
                    implicitWidth: 28
                    implicitHeight: 26
                    radius: Theme.radiusPill
                    color: refMouse.containsMouse ? Theme.surfaceContainerHighest : Theme.surfaceContainerHigh
                    Text {
                        anchors.centerIn: parent
                        text: win.scanning ? "󰑓" : "󰑐"
                        font.family: Theme.fontFamily
                        font.pixelSize: 13
                        color: Theme.fg
                    }
                    MouseArea {
                        id: refMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: win.scan()
                    }
                }

                Rectangle {
                    implicitWidth: 44
                    implicitHeight: 24
                    radius: Theme.radiusPill
                    color: Network.wifiEnabled ? Theme.primary : Theme.surfaceContainerHighest
                    border.width: 1
                    border.color: Network.wifiEnabled ? Theme.primary : Theme.border

                    Rectangle {
                        width: 18
                        height: 18
                        radius: 9
                        y: 3
                        x: Network.wifiEnabled ? 23 : 3
                        color: Network.wifiEnabled ? Theme.fgPrimary : Theme.fgMuted
                        Behavior on x { NumberAnimation { duration: 120 } }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            Network.toggleWifi();
                            rescanTimer.restart();
                        }
                    }
                }
            }

            Timer {
                id: rescanTimer
                interval: 1200
                onTriggered: win.scan()
            }

            Rectangle {
                visible: Network.connected
                Layout.fillWidth: true
                implicitHeight: 38
                radius: Theme.radiusMd
                color: Theme.primaryContainer

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    Text {
                        text: "󰄬  " + (Network.ssid || "Connected")
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeXs
                        font.weight: Font.Bold
                        color: Theme.fgPrimaryContainer
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                    }
                    Text {
                        text: Network.connectionType === "ethernet" ? "ETH" : (Network.signalStrength + "%")
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeXs
                        color: Theme.fgPrimaryContainer
                    }
                }
            }

            Text {
                visible: win.statusMsg !== ""
                text: win.statusMsg
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeXs
                color: Theme.secondary
                wrapMode: Text.Wrap
                Layout.fillWidth: true
            }

            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: Theme.border
            }

            ListView {
                id: wifiList
                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(280, Math.max(48, win.networks.length * 44))
                clip: true
                spacing: 4
                model: win.networks

                delegate: ColumnLayout {
                    id: netDelegate
                    required property var modelData
                    width: wifiList.width
                    spacing: 4

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 38
                        radius: Theme.radiusMd
                        color: netDelegate.modelData.inUse
                            ? Theme.surfaceContainerHigh
                            : (rowHover.containsMouse ? Theme.surfaceContainerHighest : Theme.surfaceContainerLow)
                        border.width: 1
                        border.color: netDelegate.modelData.inUse ? Theme.primary : Theme.border

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10
                            spacing: 8

                            Text {
                                text: win.signalIcon(netDelegate.modelData.signal)
                                font.family: Theme.fontFamily
                                font.pixelSize: 13
                                color: netDelegate.modelData.inUse ? Theme.primary : Theme.secondary
                            }

                            Text {
                                text: netDelegate.modelData.ssid
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeXs
                                font.weight: netDelegate.modelData.inUse ? Font.Bold : Font.Medium
                                color: Theme.fg
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                            }

                            Text {
                                visible: netDelegate.modelData.secured && !netDelegate.modelData.inUse
                                text: "󰌾"
                                font.family: Theme.fontFamily
                                font.pixelSize: 11
                                color: Theme.fgMuted
                            }

                            Text {
                                text: netDelegate.modelData.signal + "%"
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeXs
                                color: Theme.fgMuted
                            }
                        }

                        MouseArea {
                            id: rowHover
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (netDelegate.modelData.inUse)
                                    return;
                                if (netDelegate.modelData.secured) {
                                    win.passwordSsid = (win.passwordSsid === netDelegate.modelData.ssid) ? "" : netDelegate.modelData.ssid;
                                } else {
                                    win.connectTo(netDelegate.modelData.ssid, "", "");
                                }
                            }
                        }
                    }

                    RowLayout {
                        visible: win.passwordSsid === netDelegate.modelData.ssid
                        Layout.fillWidth: true
                        spacing: 6

                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 30
                            radius: Theme.radiusSm
                            color: Theme.surfaceContainerHigh
                            border.width: 1
                            border.color: pwInput.activeFocus ? Theme.primary : Theme.border

                            TextInput {
                                id: pwInput
                                anchors.fill: parent
                                anchors.leftMargin: 8
                                anchors.rightMargin: 8
                                verticalAlignment: TextInput.AlignVCenter
                                echoMode: TextInput.Password
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeXs
                                color: Theme.fg
                                clip: true
                                onAccepted: win.connectTo(netDelegate.modelData.ssid, netDelegate.modelData.security, text)
                                Keys.onEscapePressed: win.passwordSsid = ""
                            }
                        }

                        Rectangle {
                            implicitWidth: 64
                            implicitHeight: 30
                            radius: Theme.radiusSm
                            color: Theme.primary
                            Text {
                                anchors.centerIn: parent
                                text: "Join"
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeXs
                                font.weight: Font.Bold
                                color: Theme.fgPrimary
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: win.connectTo(netDelegate.modelData.ssid, netDelegate.modelData.security, pwInput.text)
                            }
                        }
                    }
                }
            }

            Text {
                visible: win.networks.length === 0 && !win.scanning
                text: Network.wifiEnabled ? "No Wi-Fi networks found" : "Wi-Fi is turned off"
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeXs
                color: Theme.fgMuted
                Layout.alignment: Qt.AlignHCenter
            }
        }
    }
}
