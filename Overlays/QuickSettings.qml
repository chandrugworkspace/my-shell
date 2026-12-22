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

    visible: win.shellRoot ? win.shellRoot.quickSettingsOpen : false

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "my-shell-quicksettings"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    exclusionMode: ExclusionMode.Ignore

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"

    property string clockStr: ""
    property string userStr: Quickshell.env("USER") || "chandru"
    property string hostStr: "host"
    property string uptimeStr: "up 0m"
    property real cpuGhz: 0.0
    property var cpuHistory: [4, 6, 5, 8, 6, 4, 7, 5, 4, 6, 8, 5, 4, 5]

    property real netDownKbps: 0
    property real netUpKbps: 0
    property real diskReadMbps: 0
    property real diskWriteMbps: 0
    property real _prevNetRx: -1
    property real _prevNetTx: -1
    property real _prevDiskR: -1
    property real _prevDiskW: -1

    property bool btOn: false
    property bool nightLightOn: false
    property bool keepAwakeOn: false
    property bool micMuted: false
    property bool gameModeOn: false
    property string powerProfile: "balanced"
    property int brightnessPercent: 50

    IdleInhibitor {
        window: win
        enabled: win.keepAwakeOn
    }

    function pad3(n) {
        const v = Math.max(0, Math.round(n));
        if (v < 10) return "00" + v;
        if (v < 100) return "0" + v;
        return String(v);
    }

    function close() {
        if (win.shellRoot)
            win.shellRoot.quickSettingsOpen = false;
    }

    function refreshAll() {
        win.clockStr = Qt.formatDateTime(new Date(), "ddd d MMM  HH:mm");
        if (!metaProc.running) metaProc.running = true;
        if (!ioProc.running) ioProc.running = true;
        if (!stateProc.running) stateProc.running = true;
        if (!brightReadProc.running) brightReadProc.running = true;
    }

    onVisibleChanged: {
        if (win.visible) {
            win.refreshAll();
            keyCatch.forceActiveFocus();
        }
    }

    Timer {
        interval: 2000
        running: win.visible
        repeat: true
        onTriggered: {
            win.clockStr = Qt.formatDateTime(new Date(), "ddd d MMM  HH:mm");
            if (!ioProc.running) ioProc.running = true;
            if (!metaProc.running) metaProc.running = true;
            const h = win.cpuHistory.slice();
            h.push(SystemState.cpuPercent);
            if (h.length > 26) h.shift();
            win.cpuHistory = h;
            sparkCanvas.requestPaint();
        }
    }

    Process {
        id: metaProc
        command: [
            "sh", "-c",
            "hostname; echo '---'; uptime -p 2>/dev/null || echo 'up'; echo '---'; awk '/cpu MHz/{s+=$4;c++} END{if(c>0) printf \"%.2f\", (s/c)/1000}' /proc/cpuinfo"
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                const p = text.split("---");
                if (p.length >= 1 && p[0].trim())
                    win.hostStr = p[0].trim();
                if (p.length >= 2 && p[1].trim())
                    win.uptimeStr = p[1].trim();
                if (p.length >= 3 && p[2].trim())
                    win.cpuGhz = parseFloat(p[2].trim()) || 0;
            }
        }
    }

    Process {
        id: ioProc
        command: [
            "sh", "-c",
            "awk 'NR>2 && $1!~/lo:/{rx+=$2; tx+=$10} END{print rx, tx}' /proc/net/dev; echo '---'; awk '$3~/^(nvme|sd|vd)/ && $3!~/p[0-9]+$/ && $3!~/[0-9]+$/{r+=$6; w+=$10} END{print r, w}' /proc/diskstats"
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                const p = text.split("---");
                if (p.length >= 1) {
                    const n = p[0].trim().split(/\s+/);
                    if (n.length >= 2) {
                        const rx = Number(n[0]) || 0;
                        const tx = Number(n[1]) || 0;
                        if (win._prevNetRx >= 0) {
                            win.netDownKbps = Math.max(0, Math.round(((rx - win._prevNetRx) / 2.0) / 1024));
                            win.netUpKbps = Math.max(0, Math.round(((tx - win._prevNetTx) / 2.0) / 1024));
                        }
                        win._prevNetRx = rx;
                        win._prevNetTx = tx;
                    }
                }
                if (p.length >= 2) {
                    const d = p[1].trim().split(/\s+/);
                    if (d.length >= 2) {
                        const r = Number(d[0]) || 0;
                        const w = Number(d[1]) || 0;
                        if (win._prevDiskR >= 0) {
                            win.diskReadMbps = Math.max(0, Math.round((((r - win._prevDiskR) * 512) / 2.0 / 1048576) * 10) / 10);
                            win.diskWriteMbps = Math.max(0, Math.round((((w - win._prevDiskW) * 512) / 2.0 / 1048576) * 10) / 10);
                        }
                        win._prevDiskR = r;
                        win._prevDiskW = w;
                    }
                }
            }
        }
    }

    Process {
        id: stateProc
        command: [
            "sh", "-c",
            "bluetoothctl show 2>/dev/null | grep -q 'Powered: yes' && echo bt:1 || echo bt:0; (pgrep -x hyprsunset >/dev/null || pgrep -x wlsunset >/dev/null) && echo nl:1 || echo nl:0; wpctl get-volume @DEFAULT_AUDIO_SOURCE@ 2>/dev/null | grep -q MUTED && echo mic:1 || echo mic:0; command -v powerprofilesctl >/dev/null && powerprofilesctl get 2>/dev/null || echo balanced"
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n");
                for (let i = 0; i < lines.length; i++) {
                    const l = lines[i].trim();
                    if (l === "bt:1") win.btOn = true;
                    else if (l === "bt:0") win.btOn = false;
                    else if (l === "nl:1") win.nightLightOn = true;
                    else if (l === "nl:0") win.nightLightOn = false;
                    else if (l === "mic:1") win.micMuted = true;
                    else if (l === "mic:0") win.micMuted = false;
                    else if (l === "power-saver" || l === "balanced" || l === "performance")
                        win.powerProfile = l;
                }
            }
        }
    }

    Process {
        id: brightReadProc
        command: ["sh", "-c", "brightnessctl -m 2>/dev/null | cut -d, -f4 | tr -d '%' | head -n1"]
        stdout: StdioCollector {
            onStreamFinished: {
                const v = parseInt(text.trim(), 10);
                if (!isNaN(v))
                    win.brightnessPercent = Math.max(1, Math.min(100, v));
            }
        }
    }

    Process { id: actionProc }

    function runCmd(cmd) {
        actionProc.command = ["sh", "-c", cmd];
        actionProc.running = false;
        actionProc.running = true;
    }

    function setBrightness(pct) {
        const clamped = Math.max(1, Math.min(100, Math.round(pct)));
        win.brightnessPercent = clamped;
        win.runCmd("brightnessctl set " + clamped + "%");
    }

    function setPowerProfile(mode) {
        win.powerProfile = mode;
        win.runCmd("command -v powerprofilesctl >/dev/null && powerprofilesctl set " + mode);
    }

    function powerCaption() {
        if (win.powerProfile === "power-saver") return "Lower clock speeds, maximizes battery life";
        if (win.powerProfile === "performance") return "Full speed, uses more power";
        return "Balanced performance and efficiency";
    }

    component SecHeader: RowLayout {
        property string num: "01"
        property string label: "SECTION"
        Layout.fillWidth: true
        spacing: 6
        Text {
            text: parent.num + " / 05"
            font.family: Theme.fontFamily
            font.pixelSize: 9
            font.weight: Font.Bold
            color: Theme.primary
        }
        Rectangle {
            Layout.preferredWidth: 18
            height: 1
            color: Theme.borderStrong
        }
        Text {
            text: parent.label
            font.family: Theme.fontFamily
            font.pixelSize: 9
            font.weight: Font.Bold
            font.letterSpacing: 1.2
            color: Theme.fgMuted
        }
        Rectangle {
            Layout.fillWidth: true
            height: 1
            color: Theme.border
        }
    }

    component ToggleCard: Rectangle {
        id: tc
        property string icon: ""
        property string title: ""
        property string subtitle: ""
        property bool active: false
        property bool hasChevron: false
        signal toggled()
        signal detailClicked()

        Layout.fillWidth: true
        Layout.preferredHeight: 46
        radius: 6
        color: tc.active ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.14) : Theme.surfaceContainerLow
        border.width: 1
        border.color: tc.active ? Theme.primary : Theme.border

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 8
            spacing: 8

            Text {
                text: tc.icon
                font.family: Theme.fontFamily
                font.pixelSize: 14
                color: tc.active ? Theme.primary : Theme.fgMuted
            }

            Column {
                Layout.fillWidth: true
                spacing: 1
                Text {
                    text: tc.title
                    font.family: Theme.fontFamily
                    font.pixelSize: 10
                    font.weight: Font.Bold
                    color: Theme.fg
                    elide: Text.ElideRight
                    width: parent.width
                }
                Text {
                    text: tc.subtitle
                    font.family: Theme.fontFamily
                    font.pixelSize: 9
                    color: tc.active ? Theme.primary : Theme.fgMuted
                    elide: Text.ElideRight
                    width: parent.width
                }
            }

            Rectangle {
                visible: tc.hasChevron
                width: 18
                height: 24
                radius: 4
                color: chevMouse.containsMouse ? Theme.surfaceContainerHighest : "transparent"
                Text {
                    anchors.centerIn: parent
                    text: "›"
                    font.family: Theme.fontFamily
                    font.pixelSize: 14
                    color: Theme.fgMuted
                }
                MouseArea {
                    id: chevMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: tc.detailClicked()
                }
            }
        }

        MouseArea {
            anchors.fill: parent
            anchors.rightMargin: tc.hasChevron ? 26 : 0
            cursorShape: Qt.PointingHandCursor
            onClicked: tc.toggled()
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
        width: 400
        height: Math.min(parent.height - 64, bodyCol.implicitHeight + 28)
        radius: 10
        color: Qt.rgba(Theme.surfaceContainerLowest.r, Theme.surfaceContainerLowest.g, Theme.surfaceContainerLowest.b, 0.97)
        border.width: 1
        border.color: Theme.borderStrong
        clip: true

        MouseArea { anchors.fill: parent }

        Flickable {
            anchors.fill: parent
            anchors.margins: 14
            contentHeight: bodyCol.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            ColumnLayout {
                id: bodyCol
                width: parent.width
                spacing: 11

                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        text: "§ QUICK SETTINGS"
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                        font.weight: Font.Bold
                        font.letterSpacing: 1.3
                        color: Theme.primary
                        Layout.fillWidth: true
                    }
                    Text {
                        text: win.clockStr
                        font.family: Theme.fontFamily
                        font.pixelSize: 10
                        color: Theme.fgMuted
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    height: 1
                    color: Theme.borderStrong
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    Rectangle {
                        width: 34
                        height: 34
                        radius: 6
                        color: Theme.primaryContainer
                        border.width: 1
                        border.color: Theme.primary
                        Text {
                            anchors.centerIn: parent
                            text: win.userStr.charAt(0).toUpperCase()
                            font.family: Theme.fontFamily
                            font.pixelSize: 15
                            font.weight: Font.Bold
                            color: Theme.fgPrimaryContainer
                        }
                    }

                    Column {
                        Layout.fillWidth: true
                        spacing: 1
                        Text {
                            text: win.userStr
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            font.weight: Font.Bold
                            color: Theme.fg
                        }
                        Text {
                            text: win.hostStr + "  ·  " + win.uptimeStr
                            font.family: Theme.fontFamily
                            font.pixelSize: 9
                            color: Theme.fgMuted
                            elide: Text.ElideRight
                            width: parent.width
                        }
                    }
                }

                SecHeader { num: "01"; label: "SYSTEM" }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 62
                    radius: 6
                    color: Theme.surfaceContainerLow
                    border.width: 1
                    border.color: Theme.border

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 10
                        spacing: 10

                        Column {
                            spacing: 2
                            Text {
                                text: "PROCESSOR"
                                font.family: Theme.fontFamily
                                font.pixelSize: 8
                                font.letterSpacing: 1
                                color: Theme.fgMuted
                            }
                            Text {
                                text: win.pad3(SystemState.cpuPercent) + "%"
                                font.family: Theme.fontFamily
                                font.pixelSize: 22
                                font.weight: Font.Bold
                                color: Theme.primary
                            }
                            Text {
                                text: (win.cpuGhz > 0 ? win.cpuGhz.toFixed(2) + " GHz · " : "") + (SystemState.tempC > 0 ? SystemState.tempC + "°C" : "--°C")
                                font.family: Theme.fontFamily
                                font.pixelSize: 9
                                color: Theme.fgMuted
                            }
                        }

                        Canvas {
                            id: sparkCanvas
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            onPaint: {
                                const ctx = getContext("2d");
                                ctx.clearRect(0, 0, width, height);
                                const data = win.cpuHistory;
                                if (!data || data.length < 2) return;
                                ctx.beginPath();
                                const step = width / (data.length - 1);
                                for (let i = 0; i < data.length; i++) {
                                    const x = i * step;
                                    const y = height - 4 - (Math.min(100, data[i]) / 100.0) * (height - 8);
                                    if (i === 0) ctx.moveTo(x, y);
                                    else ctx.lineTo(x, y);
                                }
                                ctx.strokeStyle = Theme.primary;
                                ctx.lineWidth = 1.8;
                                ctx.stroke();
                            }
                        }
                    }
                }

                GridLayout {
                    Layout.fillWidth: true
                    columns: 2
                    columnSpacing: 8
                    rowSpacing: 8

                    Repeater {
                        model: [
                            { label: "MEMORY",  val: SystemState.memUsedGb + " / " + SystemState.memTotalGb + " GiB", pct: SystemState.memPercent / 100.0 },
                            { label: "NETWORK", val: "↓ " + win.netDownKbps + "  ↑ " + win.netUpKbps + " KB/s", pct: Math.min(1, (win.netDownKbps + win.netUpKbps) / 4096) },
                            { label: "DISK",    val: "R " + win.diskReadMbps + "  W " + win.diskWriteMbps + " MB/s", pct: Math.min(1, (win.diskReadMbps + win.diskWriteMbps) / 200) },
                            { label: "BATTERY", val: SystemState.batteryPercent + "% · " + (SystemState.charging ? "Charging" : "On battery"), pct: SystemState.batteryPercent / 100.0 }
                        ]
                        Rectangle {
                            required property var modelData
                            Layout.fillWidth: true
                            Layout.preferredHeight: 44
                            radius: 6
                            color: Theme.surfaceContainerLow
                            border.width: 1
                            border.color: Theme.border
                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: 8
                                spacing: 3
                                Text {
                                    text: parent.parent.modelData.label
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 8
                                    font.letterSpacing: 1
                                    color: Theme.fgMuted
                                }
                                Text {
                                    text: parent.parent.modelData.val
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 9
                                    font.weight: Font.Bold
                                    color: Theme.fg
                                    elide: Text.ElideRight
                                    Layout.fillWidth: true
                                }
                                Rectangle {
                                    Layout.fillWidth: true
                                    height: 3
                                    radius: 1
                                    color: Theme.surfaceContainerHighest
                                    Rectangle {
                                        width: parent.width * Math.max(0.02, Math.min(1, parent.parent.parent.modelData.pct))
                                        height: parent.height
                                        radius: 1
                                        color: Theme.primary
                                    }
                                }
                            }
                        }
                    }
                }

                SecHeader { num: "02"; label: "CONNECTIONS" }

                GridLayout {
                    Layout.fillWidth: true
                    columns: 2
                    columnSpacing: 8
                    rowSpacing: 8

                    ToggleCard {
                        icon: Network.icon()
                        title: "Wi-Fi"
                        subtitle: Network.connected ? (Network.ssid || "Connected") : (Network.wifiEnabled ? "Disconnected" : "OFF")
                        active: Network.wifiEnabled
                        hasChevron: true
                        onToggled: Network.toggleWifi()
                        onDetailClicked: {
                            if (win.shellRoot) win.shellRoot.toggleNetworkPopup();
                        }
                    }

                    ToggleCard {
                        icon: "󰂯"
                        title: "Bluetooth"
                        subtitle: win.btOn ? "ON" : "OFF"
                        active: win.btOn
                        onToggled: {
                            win.btOn = !win.btOn;
                            win.runCmd("bluetoothctl power " + (win.btOn ? "on" : "off"));
                        }
                    }

                    ToggleCard {
                        icon: "󰖔"
                        title: "Night light"
                        subtitle: win.nightLightOn ? "ON" : "OFF"
                        active: win.nightLightOn
                        onToggled: {
                            win.nightLightOn = !win.nightLightOn;
                            if (win.nightLightOn)
                                win.runCmd("command -v hyprsunset >/dev/null && hyprsunset -t 4500 &");
                            else
                                win.runCmd("pkill -x hyprsunset; pkill -x wlsunset");
                        }
                    }

                    ToggleCard {
                        icon: "󰅶"
                        title: "Keep awake"
                        subtitle: win.keepAwakeOn ? "ON" : "OFF"
                        active: win.keepAwakeOn
                        onToggled: win.keepAwakeOn = !win.keepAwakeOn
                    }

                    ToggleCard {
                        icon: "󰂛"
                        title: "Do not disturb"
                        subtitle: (win.shellRoot && win.shellRoot.dndEnabled) ? "ON" : "OFF"
                        active: !!(win.shellRoot && win.shellRoot.dndEnabled)
                        onToggled: {
                            if (win.shellRoot)
                                win.shellRoot.dndEnabled = !win.shellRoot.dndEnabled;
                        }
                    }

                    ToggleCard {
                        icon: win.micMuted ? "󰍭" : "󰍬"
                        title: "Microphone"
                        subtitle: win.micMuted ? "MUTED" : "ON"
                        active: !win.micMuted
                        onToggled: {
                            win.micMuted = !win.micMuted;
                            win.runCmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle");
                        }
                    }

                    ToggleCard {
                        Layout.columnSpan: 2
                        icon: "󰊗"
                        title: "Game mode"
                        subtitle: win.gameModeOn ? "ON (animations & blur disabled)" : "OFF"
                        active: win.gameModeOn
                        onToggled: {
                            win.gameModeOn = !win.gameModeOn;
                            const v = win.gameModeOn ? "0" : "1";
                            win.runCmd("hyprctl keyword animations:enabled " + v + "; hyprctl keyword decoration:blur:enabled " + v);
                        }
                    }
                }

                SecHeader { num: "03"; label: "POWER MODE" }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 4

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6
                        Repeater {
                            model: [
                                { id: "power-saver", label: "Power saver" },
                                { id: "balanced",    label: "Balanced" },
                                { id: "performance", label: "Performance" }
                            ]
                            Rectangle {
                                required property var modelData
                                readonly property bool sel: win.powerProfile === modelData.id
                                Layout.fillWidth: true
                                Layout.preferredHeight: 30
                                radius: 6
                                color: sel ? Theme.primaryContainer : Theme.surfaceContainerLow
                                border.width: 1
                                border.color: sel ? Theme.primary : Theme.border

                                Text {
                                    anchors.centerIn: parent
                                    text: parent.modelData.label
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 9
                                    font.weight: parent.sel ? Font.Bold : Font.Medium
                                    color: parent.sel ? Theme.fgPrimaryContainer : Theme.fgMuted
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: win.setPowerProfile(parent.modelData.id)
                                }
                            }
                        }
                    }

                    Text {
                        text: win.powerCaption()
                        font.family: Theme.fontFamily
                        font.pixelSize: 9
                        color: Theme.fgMuted
                    }
                }

                SecHeader { num: "04"; label: "VOLUME AND BRIGHTNESS" }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        Rectangle {
                            width: 28
                            height: 28
                            radius: 6
                            color: Theme.surfaceContainerHigh
                            border.width: 1
                            border.color: Theme.border
                            Text {
                                anchors.centerIn: parent
                                text: Audio.icon()
                                font.family: Theme.fontFamily
                                font.pixelSize: 13
                                color: Audio.muted ? Theme.error : Theme.primary
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: Audio.toggleMute()
                            }
                        }

                        Item {
                            Layout.fillWidth: true
                            height: 24
                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width
                                height: 6
                                radius: 3
                                color: Theme.surfaceContainerHighest
                                Rectangle {
                                    width: parent.width * Math.min(1, Audio.volumePercent / 100)
                                    height: parent.height
                                    radius: 3
                                    color: Audio.muted ? Theme.error : Theme.primary
                                }
                            }
                            Rectangle {
                                width: 12
                                height: 18
                                radius: 3
                                anchors.verticalCenter: parent.verticalCenter
                                x: Math.max(0, Math.min(parent.width - width, parent.width * (Audio.volumePercent / 100) - width / 2))
                                color: Theme.primary
                                border.width: 1
                                border.color: Theme.surfaceContainerLowest
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: mouse => Audio.setVolume((mouse.x / width) * 100)
                                onPositionChanged: mouse => { if (pressed) Audio.setVolume((mouse.x / width) * 100); }
                            }
                        }

                        Text {
                            Layout.preferredWidth: 34
                            horizontalAlignment: Text.AlignRight
                            text: win.pad3(Audio.volumePercent) + "%"
                            font.family: Theme.fontFamily
                            font.pixelSize: 9
                            font.weight: Font.Bold
                            color: Theme.fg
                        }

                        Rectangle {
                            width: 24
                            height: 28
                            radius: 6
                            color: Theme.surfaceContainerLow
                            border.width: 1
                            border.color: Theme.border
                            Text { anchors.centerIn: parent; text: "›"; color: Theme.fgMuted; font.family: Theme.fontFamily }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: { if (win.shellRoot) win.shellRoot.toggleAudioPopup(); }
                            }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        Rectangle {
                            width: 28
                            height: 28
                            radius: 6
                            color: Theme.surfaceContainerHigh
                            border.width: 1
                            border.color: Theme.border
                            Text {
                                anchors.centerIn: parent
                                text: "󰃠"
                                font.family: Theme.fontFamily
                                font.pixelSize: 13
                                color: Theme.tertiary
                            }
                        }

                        Item {
                            Layout.fillWidth: true
                            height: 24
                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width
                                height: 6
                                radius: 3
                                color: Theme.surfaceContainerHighest
                                Rectangle {
                                    width: parent.width * Math.min(1, win.brightnessPercent / 100)
                                    height: parent.height
                                    radius: 3
                                    color: Theme.tertiary
                                }
                            }
                            Rectangle {
                                width: 12
                                height: 18
                                radius: 3
                                anchors.verticalCenter: parent.verticalCenter
                                x: Math.max(0, Math.min(parent.width - width, parent.width * (win.brightnessPercent / 100) - width / 2))
                                color: Theme.tertiary
                                border.width: 1
                                border.color: Theme.surfaceContainerLowest
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: mouse => win.setBrightness((mouse.x / width) * 100)
                                onPositionChanged: mouse => { if (pressed) win.setBrightness((mouse.x / width) * 100); }
                            }
                        }

                        Text {
                            Layout.preferredWidth: 34
                            horizontalAlignment: Text.AlignRight
                            text: win.pad3(win.brightnessPercent) + "%"
                            font.family: Theme.fontFamily
                            font.pixelSize: 9
                            font.weight: Font.Bold
                            color: Theme.fg
                        }

                        Item { Layout.preferredWidth: 24 }
                    }
                }

                SecHeader { num: "05"; label: "SESSION" }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    Repeater {
                        model: [
                            { icon: "󰌾", label: "Lock",     cmd: "/usr/bin/ryoku-qylock-lock",       danger: false },
                            { icon: "󰤄", label: "Suspend",  cmd: "systemctl suspend",      danger: false },
                            { icon: "󰍃", label: "Log out",  cmd: "hyprctl dispatch exit",  danger: false },
                            { icon: "󰜉", label: "Reboot",   cmd: "pkill -9 -x mpvpaper 2>/dev/null; pkill -x cava 2>/dev/null; systemctl reboot",       danger: false },
                            { icon: "󰐥", label: "Power",    cmd: "pkill -9 -x mpvpaper 2>/dev/null; pkill -x cava 2>/dev/null; systemctl poweroff",     danger: true }
                        ]
                        Rectangle {
                            required property var modelData
                            Layout.fillWidth: true
                            Layout.preferredHeight: 44
                            radius: 6
                            color: sMouse.containsMouse
                                ? (modelData.danger ? Theme.errorContainer : Theme.surfaceContainerHigh)
                                : Theme.surfaceContainerLow
                            border.width: 1
                            border.color: modelData.danger ? Theme.error : Theme.border

                            Column {
                                anchors.centerIn: parent
                                spacing: 2
                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: parent.parent.modelData.icon
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 13
                                    color: parent.parent.modelData.danger ? Theme.error : Theme.fg
                                }
                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: parent.parent.modelData.label
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 8
                                    color: parent.parent.modelData.danger ? Theme.error : Theme.fgMuted
                                }
                            }

                            MouseArea {
                                id: sMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    win.close();
                                    win.runCmd(parent.modelData.cmd);
                                }
                            }
                        }
                    }

                    Rectangle {
                        Layout.preferredWidth: 38
                        Layout.preferredHeight: 44
                        radius: 6
                        color: gearMouse.containsMouse ? Theme.primaryContainer : Theme.surfaceContainerLow
                        border.width: 1
                        border.color: gearMouse.containsMouse ? Theme.primary : Theme.border
                        Text {
                            anchors.centerIn: parent
                            text: "󰒓"
                            font.family: Theme.fontFamily
                            font.pixelSize: 15
                            color: gearMouse.containsMouse ? Theme.fgPrimaryContainer : Theme.primary
                        }
                        MouseArea {
                            id: gearMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (win.shellRoot) win.shellRoot.toggleSettings();
                            }
                        }
                    }
                }
            }
        }
    }
}
