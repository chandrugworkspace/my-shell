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
    property string activePage: "home"
    property string searchQuery: ""
    property var expandedSections: ({ "appearance": true, "desktop": false, "windows": false, "devices": false, "connections": false, "system": false })

    property var wallpaperFiles: []
    property var soundFiles: []
    property var monitors: []
    property var wifiNetworks: []
    property bool btOn: false
    property string powerProfile: "balanced"
    property string hostName: "Knull"
    property string uptimeStr: "up ..."
    property int gpuPercent: 0
    property int gpuTemp: 0
    property real netDownBps: 0
    property real netUpBps: 0
    property real _prevRx: -1
    property real _prevTx: -1
    property var cpuHist: [4, 5, 3, 6, 4, 5, 4, 6, 5, 4]
    property var gpuHist: [0, 1, 0, 0, 2, 1, 0, 0, 1, 0]
    property var netHist: [0, 120, 0, 480, 180, 0, 320, 90, 0, 240]
    property string clockStr: ""

    readonly property var sections: [
        { id: "home", num: "00", title: "HOME", pages: [
            { id: "home", label: "Home" }
        ]},
        { id: "appearance", num: "01", title: "APPEARANCE", pages: [
            { id: "style", label: "Style & Theme" },
            { id: "wallpaper", label: "Wallpaper & Colours" },
            { id: "bar", label: "Bar" },
            { id: "launcher", label: "App Launcher" },
            { id: "fonts", label: "Fonts & Icons" },
            { id: "animations", label: "Animations" },
            { id: "lockscreen", label: "Lock Screen" }
        ]},
        { id: "desktop", num: "02", title: "DESKTOP", pages: [
            { id: "widgets", label: "Desktop Widgets" },
            { id: "quicksettings", label: "Quick Settings" },
            { id: "notifications", label: "Notifications & Pop-ups" },
            { id: "sounds", label: "Sounds" },
            { id: "clipboard", label: "Clipboard" }
        ]},
        { id: "windows", num: "03", title: "WINDOWS", pages: [
            { id: "winbehaviour", label: "Window Behaviour" },
            { id: "keybinds", label: "Keyboard Shortcuts" },
            { id: "wm", label: "Window Manager" }
        ]},
        { id: "devices", num: "04", title: "DEVICES", pages: [
            { id: "displays", label: "Displays" },
            { id: "keyboard", label: "Keyboard" },
            { id: "touchpad", label: "Mouse & Touchpad" }
        ]},
        { id: "connections", num: "05", title: "CONNECTIONS", pages: [
            { id: "wifi", label: "Wi-Fi & Internet" },
            { id: "ethernet", label: "Ethernet" },
            { id: "bluetooth", label: "Bluetooth" },
            { id: "audio", label: "Audio" }
        ]},
        { id: "system", num: "06", title: "SYSTEM", pages: [
            { id: "power", label: "Power & Battery" },
            { id: "graphics", label: "Graphics" },
            { id: "performance", label: "Performance" },
            { id: "time", label: "Time & Language" },
            { id: "backup", label: "Backup & Import" },
            { id: "about", label: "About" }
        ]}
    ]

    readonly property var schemeTypes: [
        "scheme-tonal-spot",
        "scheme-vibrant",
        "scheme-expressive",
        "scheme-content",
        "scheme-monochrome"
    ]

    readonly property var keybindList: [
        { keys: "SUPER + Space",    desc: "Open app launcher" },
        { keys: "SUPER + V",        desc: "Toggle physical clipboard (All / Starred)" },
        { keys: "SUPER + ,",        desc: "Toggle Settings Hub" },
        { keys: "SUPER + M",        desc: "Toggle wave audio visualizer" },
        { keys: "SUPER + Escape",   desc: "Toggle Quick Settings panel" },
        { keys: "SUPER + L",        desc: "Lock screen (ryoku-shell lock — untouched)" },
        { keys: "3-Finger Swipe",   desc: "Horizontal workspace swipe gesture" },
        { keys: "SUPER + SHIFT + S", desc: "Screenshot (ryoku-cmd-ryoshot)" },
        { keys: "SUPER + 1..6",     desc: "Switch workspace" },
        { keys: "SUPER + Q",        desc: "Close active window" },
        { keys: "SUPER + F",        desc: "Fullscreen active window" }
    ]

    visible: win.shellRoot ? win.shellRoot.settingsOpen : false

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "my-shell-settings"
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
        if (win.shellRoot)
            win.shellRoot.settingsOpen = false;
    }

    function toggleSection(secId) {
        if (secId === "home") {
            win.activePage = "home";
            return;
        }
        const next = Object.assign({}, win.expandedSections);
        next[secId] = !next[secId];
        win.expandedSections = next;
    }

    function formatRate(bps) {
        if (bps >= 1048576) return (bps / 1048576).toFixed(1) + " MB/s";
        if (bps >= 1024) return (bps / 1024).toFixed(1) + " KB/s";
        return Math.round(bps) + " B/s";
    }

    function pageMatches(page) {
        const q = win.searchQuery.trim().toLowerCase();
        if (!q) return true;
        return page.label.toLowerCase().indexOf(q) >= 0 || page.id.toLowerCase().indexOf(q) >= 0;
    }

    function sectionHasMatch(sec) {
        const q = win.searchQuery.trim().toLowerCase();
        if (!q) return true;
        if (sec.title.toLowerCase().indexOf(q) >= 0) return true;
        for (let i = 0; i < sec.pages.length; i++) {
            if (win.pageMatches(sec.pages[i])) return true;
        }
        return false;
    }

    function activePageMeta() {
        for (let i = 0; i < win.sections.length; i++) {
            const s = win.sections[i];
            for (let j = 0; j < s.pages.length; j++) {
                if (s.pages[j].id === win.activePage)
                    return { num: s.num, label: s.pages[j].label, section: s.title, slug: s.pages[j].id.toUpperCase() };
            }
        }
        return { num: "00", label: "HOME", section: "HOME", slug: "HOME" };
    }

    function runCmd(cmd) {
        actionProc.command = ["sh", "-c", cmd];
        actionProc.running = false;
        actionProc.running = true;
    }

    onVisibleChanged: {
        if (win.visible) {
            win.clockStr = Qt.formatDateTime(new Date(), "HH:mm");
            if (!wallScanProc.running) wallScanProc.running = true;
            if (!soundScanProc.running) soundScanProc.running = true;
            if (!monProc.running) monProc.running = true;
            if (!metaProc.running) metaProc.running = true;
            if (!wifiProc.running) wifiProc.running = true;
            if (!sysProc.running) sysProc.running = true;
            manualWallInput.text = Config.wallpaperPath;
            soundPathInput.text = Config.notificationSoundPath;
            keyCatch.forceActiveFocus();
        }
    }

    Timer {
        interval: 2000
        running: win.visible
        repeat: true
        onTriggered: {
            win.clockStr = Qt.formatDateTime(new Date(), "HH:mm");
            if (!metaProc.running) metaProc.running = true;
            if (!gpuProc.running) gpuProc.running = true;
            if (!netProc.running) netProc.running = true;
            const ch = win.cpuHist.slice();
            ch.push(SystemState.cpuPercent);
            if (ch.length > 24) ch.shift();
            win.cpuHist = ch;
            cpuCanvas.requestPaint();
            memCanvas.requestPaint();
        }
    }

    Process { id: actionProc }

    Process {
        id: metaProc
        command: ["sh", "-c", "hostname; echo '---'; uptime -p 2>/dev/null | sed 's/^up //' || echo '...'"]
        stdout: StdioCollector {
            onStreamFinished: {
                const p = text.split("---");
                if (p.length >= 1 && p[0].trim()) win.hostName = p[0].trim();
                if (p.length >= 2 && p[1].trim()) win.uptimeStr = p[1].trim();
            }
        }
    }

    Process {
        id: gpuProc
        command: ["sh", "-c", "nvidia-smi --query-gpu=utilization.gpu,temperature.gpu --format=csv,noheader,nounits 2>/dev/null | head -n1 || echo '0,0'"]
        stdout: StdioCollector {
            onStreamFinished: {
                const parts = text.trim().split(",");
                if (parts.length >= 2) {
                    win.gpuPercent = parseInt(parts[0].trim(), 10) || 0;
                    win.gpuTemp = parseInt(parts[1].trim(), 10) || 0;
                }
                const gh = win.gpuHist.slice();
                gh.push(win.gpuPercent);
                if (gh.length > 24) gh.shift();
                win.gpuHist = gh;
                gpuCanvas.requestPaint();
            }
        }
    }

    Process {
        id: netProc
        command: ["sh", "-c", "awk 'NR>2 && $1!~/lo:/{rx+=$2; tx+=$10} END{print rx, tx}' /proc/net/dev"]
        stdout: StdioCollector {
            onStreamFinished: {
                const cols = text.trim().split(/\s+/);
                if (cols.length >= 2) {
                    const rx = Number(cols[0]) || 0;
                    const tx = Number(cols[1]) || 0;
                    if (win._prevRx >= 0) {
                        win.netDownBps = Math.max(0, (rx - win._prevRx) / 2.0);
                        win.netUpBps = Math.max(0, (tx - win._prevTx) / 2.0);
                    }
                    win._prevRx = rx;
                    win._prevTx = tx;
                    const nh = win.netHist.slice();
                    nh.push(win.netDownBps);
                    if (nh.length > 24) nh.shift();
                    win.netHist = nh;
                    netCanvas.requestPaint();
                }
            }
        }
    }

    Process {
        id: sysProc
        command: ["sh", "-c", "bluetoothctl show 2>/dev/null | grep -q 'Powered: yes' && echo bt:1 || echo bt:0; command -v powerprofilesctl >/dev/null && powerprofilesctl get 2>/dev/null || echo balanced"]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n");
                for (let i = 0; i < lines.length; i++) {
                    const l = lines[i].trim();
                    if (l === "bt:1") win.btOn = true;
                    else if (l === "bt:0") win.btOn = false;
                    else if (l === "power-saver" || l === "balanced" || l === "performance") win.powerProfile = l;
                }
            }
        }
    }

    Process {
        id: wallScanProc
        command: ["sh", "-c", "find \"$HOME/Pictures/Wallpapers\" -maxdepth 2 -type f 2>/dev/null | grep -iE '\\.(png|jpg|jpeg|webp|avif|bmp|mp4|webm|mkv|gif)$' | sort"]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n");
                const list = [];
                for (let i = 0; i < lines.length; i++) {
                    const p = lines[i].trim();
                    if (!p) continue;
                    const parts = p.split("/");
                    list.push({ path: p, name: parts[parts.length - 1], isVideo: Wallpaper.isVideo(p) });
                }
                win.wallpaperFiles = list;
            }
        }
    }

    Process {
        id: soundScanProc
        command: ["sh", "-c", "find \"$HOME/Music\" /usr/share/sounds/freedesktop/stereo -maxdepth 2 -type f 2>/dev/null | grep -iE '\\.(wav|ogg|oga|mp3)$' | sort | head -n 16"]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n");
                const list = [];
                for (let i = 0; i < lines.length; i++) {
                    const p = lines[i].trim();
                    if (!p) continue;
                    const parts = p.split("/");
                    list.push({ path: p, name: parts[parts.length - 1] });
                }
                win.soundFiles = list;
            }
        }
    }

    Process {
        id: monProc
        command: ["hyprctl", "monitors", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { win.monitors = JSON.parse(text); } catch (e) { win.monitors = []; }
            }
        }
    }

    Process {
        id: wifiProc
        command: ["nmcli", "-t", "-f", "SSID,SIGNAL,IN-USE", "dev", "wifi", "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n");
                const seen = {};
                const list = [];
                for (let i = 0; i < lines.length; i++) {
                    const parts = lines[i].trim().split(":");
                    if (parts.length < 3) continue;
                    const inUse = parts[parts.length - 1] === "*";
                    const sig = parseInt(parts[parts.length - 2], 10) || 0;
                    const ssid = parts.slice(0, parts.length - 2).join(":").trim();
                    if (!ssid || (seen[ssid] && !inUse)) continue;
                    seen[ssid] = true;
                    list.push({ ssid: ssid, signal: sig, inUse: inUse });
                }
                win.wifiNetworks = list.slice(0, 12);
            }
        }
    }

    component TogglePill: Rectangle {
        id: tp
        property bool checked: false
        signal toggled()
        implicitWidth: 42
        implicitHeight: 22
        radius: 11
        color: tp.checked ? Theme.primary : Theme.surfaceContainerHighest
        border.width: 1
        border.color: tp.checked ? Theme.primary : Theme.border
        Rectangle {
            width: 16; height: 16; radius: 8; y: 3
            x: tp.checked ? 23 : 3
            color: tp.checked ? Theme.fgPrimary : Theme.fgMuted
            Behavior on x { NumberAnimation { duration: 120 } }
        }
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: tp.toggled() }
    }

    component HubCard: Rectangle {
        default property alias body: hcCol.data
        Layout.fillWidth: true
        implicitHeight: hcCol.implicitHeight + 24
        radius: 6
        color: Theme.surfaceContainerLow
        border.width: 1
        border.color: Theme.border
        ColumnLayout {
            id: hcCol
            anchors.fill: parent
            anchors.margins: 12
            spacing: 10
        }
    }

    component SettingRow: RowLayout {
        property string title: ""
        property string desc: ""
        default property alias control: ctrlSlot.data
        Layout.fillWidth: true
        spacing: 12
        Column {
            Layout.fillWidth: true
            spacing: 1
            Text {
                text: parent.parent.title
                font.family: Theme.fontFamily
                font.pixelSize: 11
                font.weight: Font.Bold
                color: Theme.fg
                width: parent.width
                elide: Text.ElideRight
            }
            Text {
                visible: parent.parent.desc !== ""
                text: parent.parent.desc
                font.family: Theme.fontFamily
                font.pixelSize: 9
                color: Theme.fgMuted
                width: parent.width
                wrapMode: Text.Wrap
            }
        }
        Row {
            id: ctrlSlot
            spacing: 6
            Layout.alignment: Qt.AlignVCenter
        }
    }

    Item {
        id: keyCatch
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: win.close()
        Keys.onPressed: event => {
            if (event.text === "/" && !searchInput.activeFocus) {
                searchInput.forceActiveFocus();
                event.accepted = true;
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.58)
        MouseArea { anchors.fill: parent; onClicked: win.close() }
    }

    Rectangle {
        id: hubFrame
        anchors.centerIn: parent
        width: Math.min(1120, parent.width - 40)
        height: Math.min(720, parent.height - 56)
        radius: 8
        color: Qt.rgba(Theme.surfaceContainerLowest.r, Theme.surfaceContainerLowest.g, Theme.surfaceContainerLowest.b, 0.98)
        border.width: 1
        border.color: Theme.borderStrong
        clip: true

        MouseArea { anchors.fill: parent }

        RowLayout {
            anchors.fill: parent
            spacing: 0

            Rectangle {
                id: sidebar
                Layout.preferredWidth: 248
                Layout.fillHeight: true
                color: Theme.surfaceContainerLowest

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 8

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        Text {
                            text: "󰣇"
                            font.family: Theme.fontFamily
                            font.pixelSize: 15
                            color: Theme.primary
                        }
                        Text {
                            text: "SETTINGS"
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            font.weight: Font.Bold
                            font.letterSpacing: 1.8
                            color: Theme.fg
                            Layout.fillWidth: true
                        }
                        Text {
                            text: "✕"
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            color: Theme.fgMuted
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: win.close() }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 32
                        radius: 4
                        color: Theme.surfaceContainerLow
                        border.width: 1
                        border.color: searchInput.activeFocus ? Theme.primary : Theme.border

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 8
                            anchors.rightMargin: 8
                            spacing: 6
                            Text {
                                text: "󰍉"
                                font.family: Theme.fontFamily
                                font.pixelSize: 12
                                color: Theme.fgMuted
                            }
                            TextInput {
                                id: searchInput
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                verticalAlignment: TextInput.AlignVCenter
                                font.family: Theme.fontFamily
                                font.pixelSize: 10
                                color: Theme.fg
                                clip: true
                                onTextChanged: win.searchQuery = text
                                Keys.onEscapePressed: win.close()
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    visible: !searchInput.text
                                    text: "Search settings"
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 10
                                    color: Theme.fgMuted
                                }
                            }
                            Text {
                                text: "/"
                                font.family: Theme.fontFamily
                                font.pixelSize: 10
                                color: Theme.fgMuted
                            }
                        }
                    }

                    Flickable {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        contentHeight: navCol.implicitHeight
                        boundsBehavior: Flickable.StopAtBounds

                        ColumnLayout {
                            id: navCol
                            width: parent.width
                            spacing: 3

                            Repeater {
                                model: win.sections

                                ColumnLayout {
                                    id: secBlock
                                    required property var modelData
                                    readonly property bool visibleSec: win.sectionHasMatch(modelData)
                                    readonly property bool isOpen: win.searchQuery.trim() !== "" || !!win.expandedSections[modelData.id]
                                    readonly property bool isHomeActive: modelData.id === "home" && win.activePage === "home"

                                    visible: visibleSec
                                    Layout.fillWidth: true
                                    spacing: 2

                                    Rectangle {
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: 30
                                        radius: 4
                                        color: secBlock.isHomeActive
                                            ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.16)
                                            : (secMouse.containsMouse ? Theme.surfaceContainerLow : "transparent")
                                        border.width: secBlock.isHomeActive ? 1 : 0
                                        border.color: Theme.primary

                                        RowLayout {
                                            anchors.fill: parent
                                            anchors.leftMargin: 6
                                            anchors.rightMargin: 8
                                            spacing: 6

                                            Text {
                                                visible: secBlock.modelData.id !== "home"
                                                text: secBlock.isOpen ? "⌄" : "›"
                                                font.family: Theme.fontFamily
                                                font.pixelSize: 11
                                                color: Theme.fgMuted
                                            }
                                            Text {
                                                text: secBlock.modelData.num
                                                font.family: Theme.fontFamily
                                                font.pixelSize: 9
                                                font.weight: Font.Bold
                                                color: Theme.primary
                                            }
                                            Text {
                                                text: secBlock.modelData.title
                                                font.family: Theme.fontFamily
                                                font.pixelSize: 10
                                                font.weight: Font.Bold
                                                font.letterSpacing: 0.8
                                                color: secBlock.isHomeActive ? Theme.primary : Theme.fg
                                                Layout.fillWidth: true
                                            }
                                            Text {
                                                visible: secBlock.modelData.id !== "home"
                                                text: secBlock.modelData.pages.length
                                                font.family: Theme.fontFamily
                                                font.pixelSize: 9
                                                color: Theme.fgMuted
                                            }
                                        }

                                        MouseArea {
                                            id: secMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: win.toggleSection(secBlock.modelData.id)
                                        }
                                    }

                                    Repeater {
                                        model: (secBlock.modelData.id !== "home" && secBlock.isOpen) ? secBlock.modelData.pages : []
                                        Rectangle {
                                            id: subItem
                                            required property var modelData
                                            readonly property bool sel: win.activePage === modelData.id
                                            visible: win.pageMatches(modelData)
                                            Layout.fillWidth: true
                                            Layout.preferredHeight: 26
                                            Layout.leftMargin: 14
                                            radius: 4
                                            color: sel
                                                ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.14)
                                                : (subMouse.containsMouse ? Theme.surfaceContainerLow : "transparent")

                                            Rectangle {
                                                visible: subItem.sel
                                                anchors.left: parent.left
                                                anchors.top: parent.top
                                                anchors.bottom: parent.bottom
                                                anchors.margins: 4
                                                width: 2
                                                color: Theme.primary
                                            }

                                            Text {
                                                anchors.verticalCenter: parent.verticalCenter
                                                anchors.left: parent.left
                                                anchors.leftMargin: 12
                                                text: subItem.modelData.label
                                                font.family: Theme.fontFamily
                                                font.pixelSize: 10
                                                font.weight: subItem.sel ? Font.Bold : Font.Normal
                                                color: subItem.sel ? Theme.primary : Theme.fgMuted
                                            }

                                            MouseArea {
                                                id: subMouse
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: win.activePage = subItem.modelData.id
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        height: 1
                        color: Theme.border
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        Text {
                            text: "MY-SHELL"
                            font.family: Theme.fontFamily
                            font.pixelSize: 9
                            font.letterSpacing: 1
                            color: Theme.fgMuted
                            Layout.fillWidth: true
                        }
                        Text {
                            text: "v1.0"
                            font.family: Theme.fontFamily
                            font.pixelSize: 9
                            color: Theme.primary
                        }
                    }
                }
            }

            Rectangle {
                Layout.preferredWidth: 1
                Layout.fillHeight: true
                color: Theme.borderStrong
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 0

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 38
                    color: Theme.surfaceContainerLowest

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 18
                        anchors.rightMargin: 14
                        Text {
                            text: "§ " + win.activePageMeta().num + "  " + win.activePageMeta().label.toUpperCase()
                            font.family: Theme.fontFamily
                            font.pixelSize: 10
                            font.weight: Font.Bold
                            font.letterSpacing: 1.2
                            color: Theme.primary
                            Layout.fillWidth: true
                        }
                        Text {
                            text: "HYPRLAND  ·  " + win.hostName.toUpperCase() + "  ·  " + win.clockStr
                            font.family: Theme.fontFamily
                            font.pixelSize: 9
                            color: Theme.fgMuted
                        }
                    }

                    Canvas {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        height: 6
                        onPaint: {
                            const ctx = getContext("2d");
                            ctx.clearRect(0, 0, width, height);
                            ctx.strokeStyle = Theme.borderStrong;
                            ctx.lineWidth = 1;
                            ctx.beginPath();
                            ctx.moveTo(0, height - 1);
                            ctx.lineTo(width, height - 1);
                            for (let x = 0; x < width; x += 12) {
                                const h = (x % 48 === 0) ? 5 : 2;
                                ctx.moveTo(x, height - 1);
                                ctx.lineTo(x, height - 1 - h);
                            }
                            ctx.stroke();
                        }
                    }
                }

                Flickable {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    contentHeight: pageBody.implicitHeight + 36
                    boundsBehavior: Flickable.StopAtBounds

                    ColumnLayout {
                        id: pageBody
                        x: 24
                        y: 18
                        width: parent.width - 48
                        spacing: 14

                        ColumnLayout {
                            visible: win.activePage === "home"
                            Layout.fillWidth: true
                            spacing: 14

                            RowLayout {
                                Layout.fillWidth: true
                                Column {
                                    Layout.fillWidth: true
                                    spacing: 2
                                    Text {
                                        text: Quickshell.env("USER") || "chandru"
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 28
                                        font.weight: Font.Bold
                                        color: Theme.fg
                                    }
                                    Text {
                                        text: (Quickshell.env("USER") || "chandru") + "@" + win.hostName + "   " + win.clockStr
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 10
                                        color: Theme.fgMuted
                                    }
                                }
                                Rectangle {
                                    implicitWidth: 112
                                    implicitHeight: 28
                                    radius: 4
                                    color: Theme.surfaceContainerLow
                                    border.width: 1
                                    border.color: Theme.primary
                                    Text {
                                        anchors.centerIn: parent
                                        text: "Wallpaper ›"
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 10
                                        color: Theme.primary
                                    }
                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: win.activePage = "wallpaper" }
                                }
                            }

                            HubCard {
                                Text {
                                    text: "This computer"
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 15
                                    font.weight: Font.Bold
                                    color: Theme.fg
                                }

                                GridLayout {
                                    Layout.fillWidth: true
                                    columns: 2
                                    columnSpacing: 16
                                    rowSpacing: 4

                                    Repeater {
                                        model: [
                                            { k: "os",             v: "CachyOS Linux" },
                                            { k: "window manager", v: "Hyprland" },
                                            { k: "graphics",       v: "Intel / RTX 4050" },
                                            { k: "up for",         v: win.uptimeStr },
                                            { k: "network",        v: Network.connected ? (Network.ssid || Network.connectionType) : "Disconnected" },
                                            { k: "battery",        v: SystemState.hasBattery ? (SystemState.batteryPercent + "%" + (SystemState.charging ? " (Charging)" : "")) : "AC" }
                                        ]
                                        RowLayout {
                                            required property var modelData
                                            Layout.fillWidth: true
                                            spacing: 12
                                            Text {
                                                Layout.preferredWidth: 112
                                                text: modelData.k
                                                font.family: Theme.fontFamily
                                                font.pixelSize: 10
                                                color: Theme.fgMuted
                                            }
                                            Text {
                                                text: modelData.v
                                                font.family: Theme.fontFamily
                                                font.pixelSize: 10
                                                font.weight: Font.Bold
                                                color: Theme.fg
                                                Layout.fillWidth: true
                                                elide: Text.ElideRight
                                            }
                                        }
                                    }
                                }

                                Rectangle { Layout.fillWidth: true; height: 1; color: Theme.border }

                                GridLayout {
                                    Layout.fillWidth: true
                                    columns: 2
                                    columnSpacing: 18
                                    rowSpacing: 14

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 4
                                        Text { text: "Processor"; font.family: Theme.fontFamily; font.pixelSize: 10; color: Theme.fgMuted }
                                        Text { text: SystemState.cpuPercent + "%"; font.family: Theme.fontFamily; font.pixelSize: 20; font.weight: Font.Bold; color: Theme.fg }
                                        Canvas {
                                            id: cpuCanvas
                                            Layout.fillWidth: true
                                            height: 36
                                            onPaint: {
                                                const ctx = getContext("2d");
                                                ctx.clearRect(0, 0, width, height);
                                                const d = win.cpuHist;
                                                if (d.length < 2) return;
                                                const step = width / (d.length - 1);
                                                ctx.beginPath();
                                                for (let i = 0; i < d.length; i++) {
                                                    const x = i * step;
                                                    const y = height - 2 - (Math.min(100, d[i]) / 100.0) * (height - 6);
                                                    if (i === 0) ctx.moveTo(x, y); else ctx.lineTo(x, y);
                                                }
                                                ctx.strokeStyle = Theme.primary;
                                                ctx.lineWidth = 1.6;
                                                ctx.stroke();
                                            }
                                        }
                                        Text { text: (SystemState.tempC > 0 ? SystemState.tempC + " °C" : "-- °C"); font.family: Theme.fontFamily; font.pixelSize: 9; color: Theme.fgMuted }
                                    }

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 4
                                        Text { text: "Graphics"; font.family: Theme.fontFamily; font.pixelSize: 10; color: Theme.fgMuted }
                                        Text { text: win.gpuPercent + "%"; font.family: Theme.fontFamily; font.pixelSize: 20; font.weight: Font.Bold; color: Theme.fg }
                                        Canvas {
                                            id: gpuCanvas
                                            Layout.fillWidth: true
                                            height: 36
                                            onPaint: {
                                                const ctx = getContext("2d");
                                                ctx.clearRect(0, 0, width, height);
                                                const d = win.gpuHist;
                                                if (d.length < 2) return;
                                                const step = width / (d.length - 1);
                                                ctx.beginPath();
                                                for (let i = 0; i < d.length; i++) {
                                                    const x = i * step;
                                                    const y = height - 2 - (Math.min(100, d[i]) / 100.0) * (height - 6);
                                                    if (i === 0) ctx.moveTo(x, y); else ctx.lineTo(x, y);
                                                }
                                                ctx.strokeStyle = Theme.secondary;
                                                ctx.lineWidth = 1.6;
                                                ctx.stroke();
                                            }
                                        }
                                        Text { text: (win.gpuTemp > 0 ? win.gpuTemp + " °C" : "Idle"); font.family: Theme.fontFamily; font.pixelSize: 9; color: Theme.fgMuted }
                                    }

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 4
                                        Text { text: "Memory"; font.family: Theme.fontFamily; font.pixelSize: 10; color: Theme.fgMuted }
                                        Text { text: SystemState.memPercent + "%"; font.family: Theme.fontFamily; font.pixelSize: 20; font.weight: Font.Bold; color: Theme.fg }
                                        Canvas {
                                            id: memCanvas
                                            Layout.fillWidth: true
                                            height: 16
                                            onPaint: {
                                                const ctx = getContext("2d");
                                                ctx.clearRect(0, 0, width, height);
                                                ctx.fillStyle = Theme.surfaceContainerHighest;
                                                ctx.fillRect(0, 0, width, height);
                                                const fw = width * (Math.min(100, SystemState.memPercent) / 100.0);
                                                ctx.save();
                                                ctx.beginPath();
                                                ctx.rect(0, 0, fw, height);
                                                ctx.clip();
                                                ctx.fillStyle = Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.25);
                                                ctx.fillRect(0, 0, fw, height);
                                                ctx.strokeStyle = Theme.primary;
                                                ctx.lineWidth = 1.2;
                                                for (let x = -height; x < fw + height; x += 6) {
                                                    ctx.beginPath();
                                                    ctx.moveTo(x, height);
                                                    ctx.lineTo(x + height, 0);
                                                    ctx.stroke();
                                                }
                                                ctx.restore();
                                                ctx.strokeStyle = Theme.borderStrong;
                                                ctx.strokeRect(0, 0, width, height);
                                            }
                                        }
                                        Text { text: SystemState.memUsedGb + " / " + SystemState.memTotalGb + " GB"; font.family: Theme.fontFamily; font.pixelSize: 9; color: Theme.fgMuted }
                                    }

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 4
                                        Text { text: "Network"; font.family: Theme.fontFamily; font.pixelSize: 10; color: Theme.fgMuted }
                                        Text { text: win.formatRate(win.netDownBps); font.family: Theme.fontFamily; font.pixelSize: 20; font.weight: Font.Bold; color: Theme.fg }
                                        Canvas {
                                            id: netCanvas
                                            Layout.fillWidth: true
                                            height: 36
                                            onPaint: {
                                                const ctx = getContext("2d");
                                                ctx.clearRect(0, 0, width, height);
                                                const d = win.netHist;
                                                if (d.length < 2) return;
                                                let maxV = 1024;
                                                for (let i = 0; i < d.length; i++) if (d[i] > maxV) maxV = d[i];
                                                const step = width / (d.length - 1);
                                                ctx.beginPath();
                                                ctx.moveTo(0, height);
                                                for (let i = 0; i < d.length; i++) {
                                                    const x = i * step;
                                                    const y = height - 2 - (d[i] / maxV) * (height - 6);
                                                    ctx.lineTo(x, y);
                                                }
                                                ctx.lineTo(width, height);
                                                ctx.closePath();
                                                ctx.fillStyle = Qt.rgba(Theme.tertiary.r, Theme.tertiary.g, Theme.tertiary.b, 0.22);
                                                ctx.fill();
                                                ctx.beginPath();
                                                for (let i = 0; i < d.length; i++) {
                                                    const x = i * step;
                                                    const y = height - 2 - (d[i] / maxV) * (height - 6);
                                                    if (i === 0) ctx.moveTo(x, y); else ctx.lineTo(x, y);
                                                }
                                                ctx.strokeStyle = Theme.tertiary;
                                                ctx.lineWidth = 1.6;
                                                ctx.stroke();
                                            }
                                        }
                                        Text { text: win.formatRate(win.netUpBps) + " up"; font.family: Theme.fontFamily; font.pixelSize: 9; color: Theme.fgMuted }
                                    }
                                }
                            }

                            HubCard {
                                Text {
                                    text: "Recently changed"
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 15
                                    font.weight: Font.Bold
                                    color: Theme.fg
                                }
                                Text {
                                    visible: Config.recentChanges.length === 0
                                    text: "No recent changes recorded yet."
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 10
                                    color: Theme.fgMuted
                                }
                                Repeater {
                                    model: Config.recentChanges
                                    RowLayout {
                                        required property var modelData
                                        required property int index
                                        Layout.fillWidth: true
                                        Column {
                                            Layout.fillWidth: true
                                            Text {
                                                text: modelData.label
                                                font.family: Theme.fontFamily
                                                font.pixelSize: 11
                                                font.weight: Font.Bold
                                                color: Theme.fg
                                            }
                                            Text {
                                                text: String(modelData.oldVal) + "  →  " + String(modelData.newVal)
                                                font.family: Theme.fontFamily
                                                font.pixelSize: 9
                                                color: Theme.fgMuted
                                                elide: Text.ElideRight
                                                width: parent.width
                                            }
                                        }
                                        Rectangle {
                                            implicitWidth: 68
                                            implicitHeight: 26
                                            radius: 4
                                            color: Theme.surfaceContainerHigh
                                            border.width: 1
                                            border.color: Theme.borderStrong
                                            Text {
                                                anchors.centerIn: parent
                                                text: "↺ Undo"
                                                font.family: Theme.fontFamily
                                                font.pixelSize: 9
                                                color: Theme.primary
                                            }
                                            MouseArea {
                                                anchors.fill: parent
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: {
                                                    Config.undoChange(index);
                                                    Wallpaper.syncCurrent();
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        HubCard {
                            visible: win.activePage === "style" || win.activePage === "fonts" || win.activePage === "bar" || win.activePage === "launcher" || win.activePage === "animations" || win.activePage === "lockscreen"
                            Text {
                                text: win.activePageMeta().label
                                font.family: Theme.fontFamily
                                font.pixelSize: 16
                                font.weight: Font.Bold
                                color: Theme.fg
                            }
                            GridLayout {
                                visible: win.activePage === "style"
                                Layout.fillWidth: true
                                columns: 3
                                columnSpacing: 8
                                rowSpacing: 8
                                Repeater {
                                    model: [
                                        { label: "Primary", c: Theme.primary, fg: Theme.fgPrimary },
                                        { label: "Secondary", c: Theme.secondary, fg: Theme.fgSecondary },
                                        { label: "Tertiary", c: Theme.tertiary, fg: Theme.fgTertiary },
                                        { label: "Surface Low", c: Theme.surfaceContainerLow, fg: Theme.fg },
                                        { label: "Surface High", c: Theme.surfaceContainerHigh, fg: Theme.fg },
                                        { label: "Error", c: Theme.error, fg: Theme.fgError }
                                    ]
                                    Rectangle {
                                        required property var modelData
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: 46
                                        radius: 4
                                        color: modelData.c
                                        border.width: 1
                                        border.color: Theme.border
                                        Text {
                                            anchors.centerIn: parent
                                            text: modelData.label + "\n" + String(modelData.c)
                                            horizontalAlignment: Text.AlignHCenter
                                            font.family: Theme.fontFamily
                                            font.pixelSize: 9
                                            color: modelData.fg
                                        }
                                    }
                                }
                            }
                            SettingRow {
                                visible: win.activePage === "style"
                                title: "Matugen Scheme Type"
                                desc: "Dynamic accent generation style"
                                Repeater {
                                    model: win.schemeTypes
                                    Rectangle {
                                        required property string modelData
                                        readonly property bool sel: Config.schemeType === modelData
                                        implicitWidth: stT.implicitWidth + 12
                                        implicitHeight: 24
                                        radius: 4
                                        color: sel ? Theme.primary : Theme.surfaceContainerHigh
                                        Text {
                                            id: stT; anchors.centerIn: parent
                                            text: parent.modelData.replace("scheme-", "")
                                            font.family: Theme.fontFamily; font.pixelSize: 9
                                            color: parent.sel ? Theme.fgPrimary : Theme.fg
                                        }
                                        MouseArea {
                                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                Config.recordChange("Color scheme", "schemeType", Config.schemeType, parent.modelData);
                                                Config.schemeType = parent.modelData;
                                                Config.save();
                                                Wallpaper.syncCurrent();
                                            }
                                        }
                                    }
                                }
                            }
                            GridLayout {
                                visible: win.activePage === "bar"
                                Layout.fillWidth: true
                                columns: 3
                                columnSpacing: 8
                                rowSpacing: 8
                                Repeater {
                                    model: [
                                        { id: "island",  label: "Island",  desc: "3 floating pills" },
                                        { id: "orpheus", label: "Orpheus", desc: "32px minimal strip" },
                                        { id: "dock",    label: "Dock",    desc: "Centered capsule" },
                                        { id: "notch",   label: "Notch",   desc: "Flush top notch" },
                                        { id: "sidebar", label: "Sidebar", desc: "44px left rail" }
                                    ]
                                    Rectangle {
                                        required property var modelData
                                        readonly property bool sel: Config.barStyle === modelData.id
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: 62
                                        radius: 6
                                        color: sel ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.16) : Theme.surfaceContainer
                                        border.width: sel ? 2 : 1
                                        border.color: sel ? Theme.primary : Theme.border
                                        Column {
                                            anchors.centerIn: parent
                                            spacing: 2
                                            Text { anchors.horizontalCenter: parent.horizontalCenter; text: parent.parent.modelData.label; font.family: Theme.fontFamily; font.pixelSize: 11; font.weight: Font.Bold; color: parent.parent.sel ? Theme.primary : Theme.fg }
                                            Text { anchors.horizontalCenter: parent.horizontalCenter; text: parent.parent.modelData.desc; font.family: Theme.fontFamily; font.pixelSize: 9; color: Theme.fgMuted }
                                        }
                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                Config.recordChange("Bar style", "barStyle", Config.barStyle, parent.modelData.id);
                                                Config.barStyle = parent.modelData.id;
                                                Config.save();
                                            }
                                        }
                                    }
                                }
                            }
                            GridLayout {
                                visible: win.activePage === "launcher"
                                Layout.fillWidth: true
                                columns: 2
                                columnSpacing: 10
                                rowSpacing: 10
                                Repeater {
                                    model: [
                                        { id: "hero",    label: "Hero",    desc: "Wide wallpaper banner + clock + pills" },
                                        { id: "main",    label: "Main",    desc: "Compact banner + vertical list" },
                                        { id: "okshell", label: "OkShell", desc: "Minimal dark list, no banner" },
                                        { id: "kairos",  label: "Kairos",  desc: "Clock + search + icon grid" }
                                    ]
                                    Rectangle {
                                        required property var modelData
                                        readonly property bool sel: Config.launcherStyle === modelData.id
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: 84
                                        radius: 6
                                        color: sel ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.16) : Theme.surfaceContainer
                                        border.width: sel ? 2 : 1
                                        border.color: sel ? Theme.primary : Theme.border
                                        Column {
                                            anchors.centerIn: parent
                                            spacing: 4
                                            Text { anchors.horizontalCenter: parent.horizontalCenter; text: parent.parent.modelData.label; font.family: Theme.fontFamily; font.pixelSize: 13; font.weight: Font.Bold; color: parent.parent.sel ? Theme.primary : Theme.fg }
                                            Text { anchors.horizontalCenter: parent.horizontalCenter; text: parent.parent.modelData.desc; font.family: Theme.fontFamily; font.pixelSize: 9; color: Theme.fgMuted }
                                        }
                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                Config.recordChange("Launcher style", "launcherStyle", Config.launcherStyle, parent.modelData.id);
                                                Config.launcherStyle = parent.modelData.id;
                                                Config.save();
                                            }
                                        }
                                    }
                                }
                            }
                            SettingRow {
                                visible: win.activePage === "launcher"
                                title: "Use desktop wallpaper as launcher banner"
                                desc: "Turn off to pick a custom photo for Hero & Main styles"
                                TogglePill {
                                    checked: Config.launcherFollowWallpaper
                                    onToggled: {
                                        Config.recordChange("Launcher follow wallpaper", "launcherFollowWallpaper", Config.launcherFollowWallpaper, !Config.launcherFollowWallpaper);
                                        Config.launcherFollowWallpaper = !Config.launcherFollowWallpaper;
                                        Config.save();
                                    }
                                }
                            }
                            RowLayout {
                                visible: win.activePage === "launcher" && !Config.launcherFollowWallpaper
                                Layout.fillWidth: true; spacing: 8
                                Rectangle {
                                    Layout.fillWidth: true; Layout.preferredHeight: 32; radius: 4
                                    color: Theme.surfaceContainerHigh; border.width: 1
                                    border.color: launcherBannerInput.activeFocus ? Theme.primary : Theme.border
                                    TextInput {
                                        id: launcherBannerInput
                                        anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10
                                        verticalAlignment: TextInput.AlignVCenter
                                        font.family: Theme.fontFamily; font.pixelSize: 10; color: Theme.fg; clip: true
                                        text: Config.launcherBannerPath
                                        onAccepted: { Config.launcherBannerPath = text.trim(); Config.save(); }
                                        Text {
                                            anchors.verticalCenter: parent.verticalCenter
                                            visible: !launcherBannerInput.text
                                            text: "/home/chandru/Pictures/banner.png"
                                            font.family: Theme.fontFamily; font.pixelSize: 10; color: Theme.fgMuted
                                        }
                                    }
                                }
                                Rectangle {
                                    implicitWidth: 68; implicitHeight: 32; radius: 4; color: Theme.primary
                                    Text { anchors.centerIn: parent; text: "Save"; font.family: Theme.fontFamily; font.pixelSize: 10; font.weight: Font.Bold; color: Theme.fgPrimary }
                                    MouseArea {
                                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                        onClicked: { Config.launcherBannerPath = launcherBannerInput.text.trim(); Config.save(); }
                                    }
                                }
                            }
                            GridLayout {
                                visible: win.activePage === "launcher" && !Config.launcherFollowWallpaper
                                Layout.fillWidth: true; columns: 3; columnSpacing: 8; rowSpacing: 8
                                Repeater {
                                    model: win.wallpaperFiles
                                    Rectangle {
                                        id: lbc; required property var modelData
                                        readonly property bool act: Config.launcherBannerPath === modelData.path
                                        visible: !modelData.isVideo
                                        Layout.fillWidth: true; Layout.preferredHeight: 68; radius: 6; clip: true
                                        color: Theme.surfaceContainer
                                        border.width: act ? 2 : 1
                                        border.color: act ? Theme.primary : Theme.border
                                        Image {
                                            anchors.fill: parent; fillMode: Image.PreserveAspectCrop; asynchronous: true
                                            source: lbc.modelData.isVideo ? "" : ("file://" + lbc.modelData.path)
                                        }
                                        MouseArea {
                                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                Config.recordChange("Launcher banner", "launcherBannerPath", Config.launcherBannerPath, lbc.modelData.path);
                                                launcherBannerInput.text = lbc.modelData.path;
                                                Config.launcherBannerPath = lbc.modelData.path;
                                                Config.save();
                                            }
                                        }
                                    }
                                }
                            }
                                                        SettingRow {
                                visible: win.activePage === "launcher"
                                title: "Preview Active Launcher"
                                desc: "Current style: " + Config.launcherStyle + " (SUPER + Space)"
                                Rectangle {
                                    implicitWidth: 80; implicitHeight: 26; radius: 4; color: Theme.primary
                                    Text { anchors.centerIn: parent; text: "Open"; font.family: Theme.fontFamily; font.pixelSize: 9; font.weight: Font.Bold; color: Theme.fgPrimary }
                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { if (win.shellRoot) win.shellRoot.toggleLauncher(); } }
                                }
                            }
                            SettingRow {
                                visible: win.activePage === "fonts"
                                title: "Primary Font Family"
                                desc: "Used across bar, popups, widgets, and Settings Hub"
                                Text { text: Theme.fontFamily; font.family: Theme.fontFamily; font.pixelSize: 10; font.weight: Font.Bold; color: Theme.primary }
                            }
                            SettingRow {
                                visible: win.activePage === "animations"
                                title: "Hyprland Compositor Animations"
                                desc: "Matches your Lua config in ~/.config/hypr/"
                                Rectangle {
                                    implicitWidth: 96; implicitHeight: 26; radius: 4
                                    color: Theme.surfaceContainerHigh; border.width: 1; border.color: Theme.border
                                    Text { anchors.centerIn: parent; text: "Reload Hypr"; font.family: Theme.fontFamily; font.pixelSize: 9; color: Theme.fg }
                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: win.runCmd("hyprctl reload") }
                                }
                            }
                            SettingRow {
                                visible: win.activePage === "lockscreen"
                                title: "Use current desktop wallpaper"
                                desc: "SUPER + L stays on ryoku-shell lock · SDDM: ryoku-winter (untouched)"
                                TogglePill {
                                    checked: Config.lockscreenFollowDesktop
                                    onToggled: {
                                        Config.recordChange("Lockscreen follow desktop", "lockscreenFollowDesktop", Config.lockscreenFollowDesktop, !Config.lockscreenFollowDesktop);
                                        Config.lockscreenFollowDesktop = !Config.lockscreenFollowDesktop;
                                        Config.save();
                                    }
                                }
                            }
                            RowLayout {
                                visible: win.activePage === "lockscreen" && !Config.lockscreenFollowDesktop
                                Layout.fillWidth: true; spacing: 8
                                Rectangle {
                                    Layout.fillWidth: true; Layout.preferredHeight: 32; radius: 4
                                    color: Theme.surfaceContainerHigh; border.width: 1; border.color: Theme.border
                                    TextInput {
                                        id: lockWallInput
                                        anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10
                                        verticalAlignment: TextInput.AlignVCenter
                                        font.family: Theme.fontFamily; font.pixelSize: 10; color: Theme.fg; clip: true
                                        text: Config.lockscreenWallpaperPath
                                        onAccepted: { Config.lockscreenWallpaperPath = text.trim(); Config.save(); }
                                    }
                                }
                                Rectangle {
                                    implicitWidth: 68; implicitHeight: 32; radius: 4; color: Theme.primary
                                    Text { anchors.centerIn: parent; text: "Save"; font.family: Theme.fontFamily; font.pixelSize: 10; font.weight: Font.Bold; color: Theme.fgPrimary }
                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { Config.lockscreenWallpaperPath = lockWallInput.text.trim(); Config.save(); } }
                                }
                            }
                            SettingRow {
                                visible: win.activePage === "lockscreen"
                                title: "Lock Screen Wrapper (Video Frame Support)"
                                desc: "Uses scripts/lock-with-video.sh (ffmpeg frame extract for video walls)"
                                Rectangle {
                                    implicitWidth: 96; implicitHeight: 26; radius: 4; color: Theme.surfaceContainerHigh; border.width: 1; border.color: Theme.primary
                                    Text { anchors.centerIn: parent; text: "Test Wrapper"; font.family: Theme.fontFamily; font.pixelSize: 9; color: Theme.primary }
                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { win.close(); win.runCmd("$HOME/.config/quickshell/my-shell/scripts/lock-with-video.sh"); } }
                                }
                            }
                            SettingRow {
                                visible: win.activePage === "lockscreen"
                                title: "Default Ryoku Lock"
                                desc: "Keeps your existing SUPER + L lockscreen untouched"
                                Rectangle {
                                    implicitWidth: 88; implicitHeight: 26; radius: 4; color: Theme.primary
                                    Text { anchors.centerIn: parent; text: "Test Lock"; font.family: Theme.fontFamily; font.pixelSize: 9; font.weight: Font.Bold; color: Theme.fgPrimary }
                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { win.close(); win.runCmd("ryoku-shell lock"); } }
                                }
                            }
                        }

                        HubCard {
                            visible: win.activePage === "wallpaper"
                            Text {
                                text: "Wallpaper & Colours"
                                font.family: Theme.fontFamily; font.pixelSize: 16; font.weight: Font.Bold; color: Theme.fg
                            }
                            SettingRow {
                                title: "Auto-extract palette (matugen 4.2.0)"
                                desc: "Extracts colors from static images and video first-frames"
                                TogglePill {
                                    checked: Config.autoColorSync
                                    onToggled: {
                                        Config.recordChange("Auto-color sync", "autoColorSync", Config.autoColorSync, !Config.autoColorSync);
                                        Config.autoColorSync = !Config.autoColorSync;
                                        Config.save();
                                    }
                                }
                            }
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 8
                                Rectangle {
                                    Layout.fillWidth: true; Layout.preferredHeight: 32; radius: 4
                                    color: Theme.surfaceContainerHigh; border.width: 1
                                    border.color: manualWallInput.activeFocus ? Theme.primary : Theme.border
                                    TextInput {
                                        id: manualWallInput
                                        anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10
                                        verticalAlignment: TextInput.AlignVCenter
                                        font.family: Theme.fontFamily; font.pixelSize: 10; color: Theme.fg; clip: true
                                        text: Config.wallpaperPath
                                        onAccepted: Wallpaper.apply(text.trim())
                                    }
                                }
                                Rectangle {
                                    implicitWidth: 68; implicitHeight: 32; radius: 4; color: Theme.primary
                                    Text { anchors.centerIn: parent; text: "Apply"; font.family: Theme.fontFamily; font.pixelSize: 10; font.weight: Font.Bold; color: Theme.fgPrimary }
                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Wallpaper.apply(manualWallInput.text.trim()) }
                                }
                            }
                            GridLayout {
                                Layout.fillWidth: true; columns: 2; columnSpacing: 10; rowSpacing: 10
                                Repeater {
                                    model: win.wallpaperFiles
                                    Rectangle {
                                        id: wc; required property var modelData
                                        readonly property bool act: Config.wallpaperPath === modelData.path
                                        Layout.fillWidth: true; Layout.preferredHeight: 112; radius: 6; clip: true
                                        color: Theme.surfaceContainer
                                        border.width: act ? 2 : 1
                                        border.color: act ? Theme.primary : Theme.border
                                        Image {
                                            anchors.fill: parent; fillMode: Image.PreserveAspectCrop; asynchronous: true
                                            visible: !wc.modelData.isVideo
                                            source: wc.modelData.isVideo ? "" : ("file://" + wc.modelData.path)
                                        }
                                        Rectangle {
                                            anchors.fill: parent; visible: wc.modelData.isVideo; color: Theme.surfaceContainerHigh
                                            Text { anchors.centerIn: parent; text: "󰕧 VIDEO"; font.family: Theme.fontFamily; font.pixelSize: 12; font.weight: Font.Bold; color: Theme.primary }
                                        }
                                        Rectangle {
                                            anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom; height: 24
                                            color: Qt.rgba(Theme.surfaceContainerLowest.r, Theme.surfaceContainerLowest.g, Theme.surfaceContainerLowest.b, 0.86)
                                            Text {
                                                anchors.fill: parent; anchors.leftMargin: 8; anchors.rightMargin: 8
                                                verticalAlignment: Text.AlignVCenter; elide: Text.ElideMiddle
                                                text: wc.modelData.name; font.family: Theme.fontFamily; font.pixelSize: 9
                                                color: wc.act ? Theme.primary : Theme.fg
                                            }
                                        }
                                        MouseArea {
                                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                Config.recordChange("Wallpaper", "wallpaperPath", Config.wallpaperPath, wc.modelData.path);
                                                manualWallInput.text = wc.modelData.path;
                                                Wallpaper.apply(wc.modelData.path);
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        HubCard {
                            visible: win.activePage === "widgets" || win.activePage === "quicksettings" || win.activePage === "notifications" || win.activePage === "clipboard"
                            Text {
                                text: win.activePageMeta().label
                                font.family: Theme.fontFamily; font.pixelSize: 16; font.weight: Font.Bold; color: Theme.fg
                            }
                            SettingRow {
                                visible: win.activePage === "widgets"
                                title: "Desktop Clock Widget"
                                desc: "WlrLayer.Bottom clock tinted to wallpaper"
                                TogglePill {
                                    checked: Config.clockEnabled
                                    onToggled: {
                                        Config.recordChange("Clock widget", "clockEnabled", Config.clockEnabled, !Config.clockEnabled);
                                        Config.clockEnabled = !Config.clockEnabled;
                                        Config.save();
                                    }
                                }
                            }
                            SettingRow {
                                visible: win.activePage === "widgets"
                                title: "Wave Audio Visualizer (SUPER + M)"
                                desc: "Smooth cava-driven wave (64 bars, 60 fps)"
                                TogglePill {
                                    checked: Config.visualizerEnabled
                                    onToggled: {
                                        Config.recordChange("Wave visualizer", "visualizerEnabled", Config.visualizerEnabled, !Config.visualizerEnabled);
                                        Config.visualizerEnabled = !Config.visualizerEnabled;
                                        Config.save();
                                    }
                                }
                            }
                            SettingRow {
                                visible: win.activePage === "widgets"
                                title: "Idle breathing wave"
                                TogglePill {
                                    checked: Config.visualizerIdleWave
                                    onToggled: { Config.visualizerIdleWave = !Config.visualizerIdleWave; Config.save(); }
                                }
                            }
                            SettingRow {
                                visible: win.activePage === "widgets"
                                title: "Wallpaper gradient fill"
                                TogglePill {
                                    checked: Config.visualizerGradient
                                    onToggled: { Config.visualizerGradient = !Config.visualizerGradient; Config.save(); }
                                }
                            }
                            SettingRow {
                                visible: win.activePage === "quicksettings"
                                title: "Open Quick Settings (SUPER + Escape)"
                                desc: "5-section telemetry, toggles, power mode, sliders & session"
                                Rectangle {
                                    implicitWidth: 80; implicitHeight: 26; radius: 4; color: Theme.primary
                                    Text { anchors.centerIn: parent; text: "Open"; font.family: Theme.fontFamily; font.pixelSize: 9; font.weight: Font.Bold; color: Theme.fgPrimary }
                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { if (win.shellRoot) win.shellRoot.toggleQuickSettings(); } }
                                }
                            }
                            SettingRow {
                                visible: win.activePage === "notifications"
                                title: "Do Not Disturb"
                                desc: "Silence incoming notifications and notification tones"
                                TogglePill {
                                    checked: !!(win.shellRoot && win.shellRoot.dndEnabled)
                                    onToggled: { if (win.shellRoot) win.shellRoot.dndEnabled = !win.shellRoot.dndEnabled; }
                                }
                            }
                            SettingRow {
                                visible: win.activePage === "clipboard"
                                title: "Open Physical Clipboard (SUPER + V)"
                                desc: "Includes All & persistent Starred tabs (starred.json)"
                                Rectangle {
                                    implicitWidth: 80; implicitHeight: 26; radius: 4; color: Theme.primary
                                    Text { anchors.centerIn: parent; text: "Open"; font.family: Theme.fontFamily; font.pixelSize: 9; font.weight: Font.Bold; color: Theme.fgPrimary }
                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { if (win.shellRoot) win.shellRoot.toggleClipboard(); } }
                                }
                            }
                        }

                        HubCard {
                            visible: win.activePage === "sounds" || win.activePage === "audio"
                            Text {
                                text: win.activePage === "sounds" ? "Sounds" : "Audio"
                                font.family: Theme.fontFamily; font.pixelSize: 16; font.weight: Font.Bold; color: Theme.fg
                            }
                            SettingRow {
                                title: "Output Volume"
                                desc: Audio.sinkName
                                Text { text: Audio.muted ? "Muted" : Audio.volumePercent + "%"; font.family: Theme.fontFamily; font.pixelSize: 10; font.weight: Font.Bold; color: Audio.muted ? Theme.error : Theme.primary }
                                TogglePill { checked: !Audio.muted; onToggled: Audio.toggleMute() }
                            }
                            SettingRow {
                                title: "Notification Tone"
                                desc: Config.notificationSoundEnabled ? "Enabled (pw-play)" : "Muted"
                                TogglePill {
                                    checked: Config.notificationSoundEnabled
                                    onToggled: {
                                        Config.recordChange("Notification sound", "notificationSoundEnabled", Config.notificationSoundEnabled, !Config.notificationSoundEnabled);
                                        Config.notificationSoundEnabled = !Config.notificationSoundEnabled;
                                        Config.save();
                                    }
                                }
                            }
                            RowLayout {
                                Layout.fillWidth: true; spacing: 8
                                Rectangle {
                                    Layout.fillWidth: true; Layout.preferredHeight: 32; radius: 4
                                    color: Theme.surfaceContainerHigh; border.width: 1; border.color: Theme.border
                                    TextInput {
                                        id: soundPathInput
                                        anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10
                                        verticalAlignment: TextInput.AlignVCenter
                                        font.family: Theme.fontFamily; font.pixelSize: 10; color: Theme.fg; clip: true
                                        text: Config.notificationSoundPath
                                        onAccepted: { Config.notificationSoundPath = text.trim(); Config.save(); }
                                    }
                                }
                                Rectangle {
                                    implicitWidth: 64; implicitHeight: 32; radius: 4; color: Theme.primary
                                    Text { anchors.centerIn: parent; text: "Test"; font.family: Theme.fontFamily; font.pixelSize: 10; font.weight: Font.Bold; color: Theme.fgPrimary }
                                    MouseArea {
                                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            Config.notificationSoundPath = soundPathInput.text.trim();
                                            Config.save();
                                            if (win.shellRoot) win.shellRoot.testNotificationSound();
                                        }
                                    }
                                }
                            }
                        }

                        HubCard {
                            visible: win.activePage === "keybinds" || win.activePage === "winbehaviour" || win.activePage === "wm" || win.activePage === "keyboard" || win.activePage === "touchpad"
                            Text {
                                text: win.activePageMeta().label
                                font.family: Theme.fontFamily; font.pixelSize: 16; font.weight: Font.Bold; color: Theme.fg
                            }
                            SettingRow {
                                visible: win.activePage === "keyboard"
                                title: "Keyboard Backlight"
                                desc: "asus::kbd_backlight · Level: " + Config.kbdBacklightLevel + "%"
                                TogglePill {
                                    checked: Config.kbdBacklightLevel > 0
                                    onToggled: SystemState.setKbdBacklight(Config.kbdBacklightLevel > 0 ? 0 : 100)
                                }
                            }
                            SettingRow {
                                visible: win.activePage === "keyboard"
                                title: "Backlight Level"
                                desc: "Quick brightness presets for your Vivobook keyboard"
                                Repeater {
                                    model: [
                                        { label: "Off", val: 0 },
                                        { label: "Low", val: 33 },
                                        { label: "Med", val: 66 },
                                        { label: "High", val: 100 }
                                    ]
                                    Rectangle {
                                        required property var modelData
                                        readonly property bool sel: Math.abs(Config.kbdBacklightLevel - modelData.val) <= 5
                                        implicitWidth: kbLvlTxt.implicitWidth + 16
                                        implicitHeight: 24
                                        radius: 4
                                        color: sel ? Theme.primary : Theme.surfaceContainerHigh
                                        border.width: 1
                                        border.color: sel ? Theme.primary : Theme.border
                                        Text {
                                            id: kbLvlTxt
                                            anchors.centerIn: parent
                                            text: parent.modelData.label
                                            font.family: Theme.fontFamily
                                            font.pixelSize: 9
                                            font.weight: parent.sel ? Font.Bold : Font.Normal
                                            color: parent.sel ? Theme.fgPrimary : Theme.fg
                                        }
                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: SystemState.setKbdBacklight(parent.modelData.val)
                                        }
                                    }
                                }
                            }
                            SettingRow {
                                visible: win.activePage === "keyboard"
                                title: "Auto-off on Battery"
                                desc: "Automatically turn keyboard backlight off when unplugged"
                                TogglePill {
                                    checked: Config.kbdAutoOffOnBattery
                                    onToggled: {
                                        Config.kbdAutoOffOnBattery = !Config.kbdAutoOffOnBattery;
                                        Config.save();
                                        SystemState.applyKbdBacklightForPower(SystemState.onBattery);
                                    }
                                }
                            }
                                                        SettingRow {
                                visible: win.activePage === "touchpad"
                                title: "3-Finger Horizontal Workspace Swipe"
                                desc: "Active in ~/.config/hypr/user.lua via hl.gesture(...)"
                                Text { text: "ENABLED"; font.family: Theme.fontFamily; font.pixelSize: 9; font.weight: Font.Bold; color: Theme.primary }
                            }
                            Repeater {
                                model: win.keybindList
                                RowLayout {
                                    id: kbRow
                                    required property var modelData
                                    Layout.fillWidth: true
                                    Rectangle {
                                        implicitWidth: Math.max(150, kt.implicitWidth + 14); implicitHeight: 24; radius: 4
                                        color: Theme.surfaceContainerHigh; border.width: 1; border.color: Theme.border
                                        Text { id: kt; anchors.centerIn: parent; text: kbRow.modelData.keys; font.family: Theme.fontFamily; font.pixelSize: 9; font.weight: Font.Bold; color: Theme.primary }
                                    }
                                    Text { text: modelData.desc; font.family: Theme.fontFamily; font.pixelSize: 10; color: Theme.fg; Layout.fillWidth: true }
                                }
                            }
                        }

                        HubCard {
                            visible: win.activePage === "displays" || win.activePage === "wifi" || win.activePage === "ethernet" || win.activePage === "bluetooth"
                            Text {
                                text: win.activePageMeta().label
                                font.family: Theme.fontFamily; font.pixelSize: 16; font.weight: Font.Bold; color: Theme.fg
                            }
                            Repeater {
                                model: win.activePage === "displays" ? win.monitors : []
                                RowLayout {
                                    required property var modelData
                                    Layout.fillWidth: true
                                    Text {
                                        text: modelData.name + "  " + modelData.width + "x" + modelData.height + " @ " + Math.round(modelData.refreshRate) + "Hz"
                                        font.family: Theme.fontFamily; font.pixelSize: 11; font.weight: Font.Bold; color: Theme.primary; Layout.fillWidth: true
                                    }
                                    Text {
                                        text: "scale " + modelData.scale
                                        font.family: Theme.fontFamily; font.pixelSize: 10; color: Theme.fgMuted
                                    }
                                }
                            }
                            SettingRow {
                                visible: win.activePage === "displays"
                                title: "Extend & Arrange Displays"
                                desc: "Open nwg-displays to configure multi-monitor layout, resolution & scale"
                                Rectangle {
                                    implicitWidth: 112
                                    implicitHeight: 28
                                    radius: 4
                                    color: Theme.primary
                                    Text {
                                        anchors.centerIn: parent
                                        text: "nwg-displays"
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 9
                                        font.weight: Font.Bold
                                        color: Theme.fgPrimary
                                    }
                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            win.close();
                                            Quickshell.execDetached(["nwg-displays"]);
                                        }
                                    }
                                }
                            }
                                                        SettingRow {
                                visible: win.activePage === "wifi" || win.activePage === "ethernet"
                                title: Network.connected ? (Network.ssid || "Connected") : "Disconnected"
                                desc: "Use the Wi-Fi popup in the bar to join secured networks"
                                TogglePill { checked: Network.wifiEnabled; onToggled: Network.toggleWifi() }
                            }
                            SettingRow {
                                visible: win.activePage === "bluetooth"
                                title: "Bluetooth Radio"
                                desc: win.btOn ? "Powered on" : "Powered off"
                                TogglePill {
                                    checked: win.btOn
                                    onToggled: { win.btOn = !win.btOn; win.runCmd("bluetoothctl power " + (win.btOn ? "on" : "off")); }
                                }
                            }
                        }

                        HubCard {
                            visible: win.activePage === "power" || win.activePage === "graphics" || win.activePage === "performance" || win.activePage === "time" || win.activePage === "backup" || win.activePage === "about"
                            Text {
                                text: win.activePageMeta().label
                                font.family: Theme.fontFamily; font.pixelSize: 16; font.weight: Font.Bold; color: Theme.fg
                            }
                            SettingRow {
                                visible: win.activePage === "power" || win.activePage === "performance"
                                title: "Power Profile"
                                desc: "Current: " + win.powerProfile
                                Repeater {
                                    model: ["power-saver", "balanced", "performance"]
                                    Rectangle {
                                        required property string modelData
                                        readonly property bool sel: win.powerProfile === modelData
                                        implicitWidth: pt.implicitWidth + 14; implicitHeight: 24; radius: 4
                                        color: sel ? Theme.primary : Theme.surfaceContainerHigh
                                        Text { id: pt; anchors.centerIn: parent; text: parent.modelData; font.family: Theme.fontFamily; font.pixelSize: 9; color: parent.sel ? Theme.fgPrimary : Theme.fg }
                                        MouseArea {
                                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                            onClicked: { win.powerProfile = parent.modelData; win.runCmd("command -v powerprofilesctl >/dev/null && powerprofilesctl set " + parent.modelData); }
                                        }
                                    }
                                }
                            }
                            SettingRow {
                                visible: win.activePage === "graphics"
                                title: "GPU Telemetry"
                                desc: "Intel Integrated + NVIDIA RTX 4050 (6 GB VRAM)"
                                Text { text: win.gpuPercent + "% · " + win.gpuTemp + "°C"; font.family: Theme.fontFamily; font.pixelSize: 10; font.weight: Font.Bold; color: Theme.primary }
                            }
                            SettingRow {
                                visible: win.activePage === "time"
                                title: "24-hour Clock Format"
                                TogglePill {
                                    checked: Config.clock24h
                                    onToggled: {
                                        Config.recordChange("Clock 24h", "clock24h", Config.clock24h, !Config.clock24h);
                                        Config.clock24h = !Config.clock24h;
                                        Config.save();
                                    }
                                }
                            }
                            SettingRow {
                                visible: win.activePage === "backup"
                                title: "Configuration File"
                                desc: "~/.config/quickshell/my-shell/config.json"
                                Rectangle {
                                    implicitWidth: 92; implicitHeight: 26; radius: 4; color: Theme.surfaceContainerHigh; border.width: 1; border.color: Theme.border
                                    Text { anchors.centerIn: parent; text: "Open Folder"; font.family: Theme.fontFamily; font.pixelSize: 9; color: Theme.fg }
                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: win.runCmd("xdg-open \"$HOME/.config/quickshell/my-shell\"") }
                                }
                            }
                            SettingRow {
                                visible: win.activePage === "about"
                                title: "my-shell"
                                desc: "Modular Quickshell 0.3.2 desktop shell for Hyprland on CachyOS"
                                Text { text: "v1.0"; font.family: Theme.fontFamily; font.pixelSize: 10; font.weight: Font.Bold; color: Theme.primary }
                            }
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 30
                    color: Theme.surfaceContainerLowest
                    border.width: 0

                    Rectangle { anchors.top: parent.top; anchors.left: parent.left; anchors.right: parent.right; height: 1; color: Theme.border }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 18
                        anchors.rightMargin: 14
                        spacing: 12
                        Text {
                            text: "DYNAMIC MATUGEN PALETTE"
                            font.family: Theme.fontFamily
                            font.pixelSize: 8
                            font.letterSpacing: 1.2
                            color: Theme.fgMuted
                            Layout.fillWidth: true
                        }
                        Text {
                            text: win.activePageMeta().slug
                            font.family: Theme.fontFamily
                            font.pixelSize: 8
                            font.letterSpacing: 1.2
                            color: Theme.primary
                        }
                        Row {
                            spacing: 2
                            Repeater {
                                model: [2, 1, 3, 1, 2, 2, 1, 3, 1, 2, 1, 2]
                                Rectangle {
                                    required property int modelData
                                    width: modelData
                                    height: 12
                                    color: Theme.fgMuted
                                    opacity: 0.55
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
