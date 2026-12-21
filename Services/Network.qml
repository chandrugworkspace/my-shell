pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property bool connected: false
    property string connectionType: "none"
    property string ssid: ""
    property int signalStrength: 0
    property bool wifiEnabled: true

    function icon() {
        if (!root.wifiEnabled)
            return "󰖪";
        if (!root.connected)
            return "󰤮";
        if (root.connectionType === "ethernet")
            return "󰈀";
        if (root.signalStrength >= 75)
            return "󰤨";
        if (root.signalStrength >= 50)
            return "󰤥";
        if (root.signalStrength >= 25)
            return "󰤢";
        return "󰤟";
    }

    function refresh() {
        if (!statusProc.running)
            statusProc.running = true;
    }

    function toggleWifi() {
        toggleProc.command = ["nmcli", "radio", "wifi", root.wifiEnabled ? "off" : "on"];
        toggleProc.running = true;
    }

    Timer {
        interval: 10000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }

    Process {
        id: statusProc
        command: [
            "sh", "-c",
            "nmcli radio wifi; echo '---'; nmcli -t -f ACTIVE,TYPE,NAME,DEVICE connection show --active; echo '---'; nmcli -t -f IN-USE,SSID,SIGNAL dev wifi list --rescan no 2>/dev/null | grep '^\\*:' | head -n1"
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                const sections = text.split("---");
                if (sections.length >= 1)
                    root.wifiEnabled = sections[0].trim() === "enabled";

                let isConn = false;
                let cType = "none";
                let name = "";
                if (sections.length >= 2) {
                    const lines = sections[1].trim().split("\n");
                    for (let i = 0; i < lines.length; i++) {
                        const cols = lines[i].split(":");
                        if (cols.length >= 3 && cols[0] === "yes") {
                            if (cols[1].indexOf("wireless") >= 0) {
                                isConn = true;
                                cType = "wifi";
                                name = cols[2];
                                break;
                            } else if (cols[1].indexOf("ethernet") >= 0) {
                                isConn = true;
                                cType = "ethernet";
                                name = cols[2];
                                break;
                            }
                        }
                    }
                }
                root.connected = isConn;
                root.connectionType = cType;
                root.ssid = name;

                if (sections.length >= 3 && cType === "wifi") {
                    const wline = sections[2].trim();
                    if (wline) {
                        const wcols = wline.split(":");
                        if (wcols.length >= 3) {
                            root.ssid = wcols[1] || root.ssid;
                            root.signalStrength = parseInt(wcols[2], 10) || 0;
                        }
                    }
                } else {
                    root.signalStrength = cType === "ethernet" ? 100 : 0;
                }
            }
        }
    }

    Process {
        id: toggleProc
        onExited: root.refresh()
    }
}
