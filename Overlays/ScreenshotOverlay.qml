import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import ".."

Item {
    id: root

    property bool flashing: false
    property real flashOpacity: 0.0
    property real scanProgress: 0.0

    property bool studioOpen: false
    property bool isVideoMode: false
    property string previewPath: ""
    property string videoPath: ""
    property string videoThumbPath: ""
    property int imgReloadTick: 0

    property string toolMode: "none"
    property color inkColor: Theme.primary
    property int brushSize: 4
    property var strokes: []
    property var currentStroke: null

    property bool hasCrop: false
    property real cropX: 0
    property real cropY: 0
    property real cropW: 0
    property real cropH: 0
    property real _dragStartX: 0
    property real _dragStartY: 0
    property bool _movingCrop: false
    property string _resizeCorner: ""
    property real _moveOffX: 0
    property real _moveOffY: 0

    property string statusText: ""
    property bool statusPulse: false
    property bool recording: false
    property int recSeconds: 0

    readonly property string exportPath: "/tmp/my-shell-shot-export.png"
    readonly property string homeDir: Quickshell.env("HOME")

    function trigger(path) {
        root.isVideoMode = false;
        root.previewPath = (path || "").trim();
        root.toolMode = "none";
        root.strokes = [];
        root.currentStroke = null;
        root.hasCrop = false;
        root.statusText = "";
        root.imgReloadTick += 1;

        root.flashing = true;
        root.flashOpacity = 1.0;
        root.scanProgress = 0.0;
        flashAnim.restart();
        if (root.previewPath) {
            root.studioOpen = true;
            doodleCanvas.requestPaint();
        }
    }

    function openVideoPreview(vPath, tPath) {
        root.recording = false;
        root.isVideoMode = true;
        root.videoPath = (vPath || "").trim();
        root.videoThumbPath = (tPath || "").trim();
        root.statusText = "";
        root.imgReloadTick += 1;
        root.studioOpen = true;
    }

    function setRecording(active) {
        root.recording = active;
        if (active)
            root.recSeconds = 0;
    }

    function formatRecTime(sec) {
        const m = Math.floor(sec / 60);
        const s = sec % 60;
        return (m < 10 ? "0" : "") + m + ":" + (s < 10 ? "0" : "") + s;
    }

    function flashStatus(msg) {
        root.statusText = msg;
        root.statusPulse = true;
        statusResetTimer.restart();
        pulseResetTimer.restart();
    }

    function closeStudio() {
        root.studioOpen = false;
        root.toolMode = "none";
        root.hasCrop = false;
        root.strokes = [];
        root.currentStroke = null;
    }

    function copyFlattened() {
        previewStage.grabToImage(result => {
            if (result.saveToFile(root.exportPath)) {
                copyProc.command = ["sh", "-c", "wl-copy --type image/png < \"$1\" &", "--", root.exportPath];
                copyProc.running = false;
                copyProc.running = true;
                root.flashStatus("COPIED TO CLIPBOARD");
            }
        });
    }

    function saveFlattened() {
        const ts = Qt.formatDateTime(new Date(), "yyyyMMdd-hhmmss");
        const dest = root.homeDir + "/Pictures/Screenshots/screenshot-" + ts + ".png";
        mkdirProc.command = ["mkdir", "-p", root.homeDir + "/Pictures/Screenshots"];
        mkdirProc.running = true;
        previewStage.grabToImage(result => {
            if (result.saveToFile(dest)) {
                root.flashStatus("SAVED: " + dest.split("/").pop());
            }
        });
    }

    function saveVideo() {
        if (!root.videoPath) return;
        const ts = Qt.formatDateTime(new Date(), "yyyyMMdd-hhmmss");
        const dest = root.homeDir + "/Videos/Recordings/recording-" + ts + ".mp4";
        saveVidProc.command = ["sh", "-c", "mkdir -p \"$HOME/Videos/Recordings\" && cp \"$1\" \"$2\"", "--", root.videoPath, dest];
        saveVidProc.running = true;
        root.flashStatus("SAVED: " + dest.split("/").pop());
    }

    function applyCrop() {
        if (!root.hasCrop || root.cropW < 10 || root.cropH < 10) return;
        const iw = previewImg.sourceSize.width;
        const ih = previewImg.sourceSize.height;
        const pw = previewImg.paintedWidth;
        const ph = previewImg.paintedHeight;
        if (iw <= 0 || ih <= 0 || pw <= 0 || ph <= 0) return;
        const offX = (previewImg.width - pw) * 0.5;
        const offY = (previewImg.height - ph) * 0.5;
        const rx = Math.max(0, (root.cropX - offX) / pw);
        const ry = Math.max(0, (root.cropY - offY) / ph);
        const rw = Math.min(1 - rx, root.cropW / pw);
        const rh = Math.min(1 - ry, root.cropH / ph);
        const cx = Math.round(rx * iw);
        const cy = Math.round(ry * ih);
        const cw = Math.max(8, Math.round(rw * iw));
        const ch = Math.max(8, Math.round(rh * ih));
        const tmpOut = "/tmp/my-shell-shot-cropped.png";
        cropProc.command = [
            "sh", "-c",
            "ffmpeg -y -i \"$1\" -vf \"crop=" + cw + ":" + ch + ":" + cx + ":" + cy + "\" \"$2\" && mv \"$2\" \"$1\"",
            "--", root.previewPath, tmpOut
        ];
        cropProc.running = true;
    }

    ParallelAnimation {
        id: flashAnim
        NumberAnimation { target: root; property: "flashOpacity"; from: 1.0; to: 0.0; duration: 360; easing.type: Easing.OutCubic }
        NumberAnimation { target: root; property: "scanProgress"; from: 0.0; to: 1.0; duration: 300; easing.type: Easing.OutQuart }
        onFinished: root.flashing = false
    }

    Timer { id: statusResetTimer; interval: 2200; onTriggered: root.statusText = "" }
    Timer { id: pulseResetTimer; interval: 320; onTriggered: root.statusPulse = false }
    Timer { interval: 1000; running: root.recording; repeat: true; onTriggered: root.recSeconds += 1 }

    Process { id: copyProc }
    Process { id: mkdirProc }
    Process { id: saveVidProc }
    Process { id: openProc }
    Process { id: recStartProc }
    Process {
        id: cropProc
        onExited: (code, status) => {
            if (code === 0) {
                root.hasCrop = false;
                root.toolMode = "none";
                root.strokes = [];
                root.imgReloadTick += 1;
                doodleCanvas.requestPaint();
                root.flashStatus("CROPPED");
            }
        }
    }

    PanelWindow {
        visible: root.flashing
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "my-shell-screenshot-flash"
        exclusionMode: ExclusionMode.Ignore
        anchors { top: true; bottom: true; left: true; right: true }
        color: "transparent"

        Rectangle { anchors.fill: parent; color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, root.flashOpacity * 0.14) }
        Rectangle { anchors.fill: parent; color: "transparent"; border.width: 3; border.color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, root.flashOpacity * 0.95) }
        Rectangle { anchors.left: parent.left; anchors.right: parent.right; y: root.scanProgress * parent.height; height: 3; color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, root.flashOpacity * 0.9) }

        Item {
            anchors.fill: parent; anchors.margins: 18; opacity: root.flashOpacity
            Rectangle { x: 0; y: 0; width: 32; height: 3; color: Theme.primary }
            Rectangle { x: 0; y: 0; width: 3; height: 32; color: Theme.primary }
            Rectangle { anchors.right: parent.right; y: 0; width: 32; height: 3; color: Theme.primary }
            Rectangle { anchors.right: parent.right; y: 0; width: 3; height: 32; color: Theme.primary }
            Rectangle { x: 0; anchors.bottom: parent.bottom; width: 32; height: 3; color: Theme.primary }
            Rectangle { x: 0; anchors.bottom: parent.bottom; width: 3; height: 32; color: Theme.primary }
            Rectangle { anchors.right: parent.right; anchors.bottom: parent.bottom; width: 32; height: 3; color: Theme.primary }
            Rectangle { anchors.right: parent.right; anchors.bottom: parent.bottom; width: 3; height: 32; color: Theme.primary }
        }
    }

    PanelWindow {
        visible: root.recording
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "my-shell-record-hud"
        exclusionMode: ExclusionMode.Ignore
        anchors { top: true }
        margins { top: 52 }
        implicitWidth: 196
        implicitHeight: 36
        color: "transparent"

        Rectangle {
            anchors.fill: parent; radius: 18
            color: Qt.rgba(Theme.surfaceContainerLowest.r, Theme.surfaceContainerLowest.g, Theme.surfaceContainerLowest.b, 0.97)
            border.width: 1; border.color: Theme.error
            RowLayout {
                anchors.centerIn: parent; spacing: 8
                Rectangle {
                    width: 10; height: 10; radius: 5; color: Theme.error
                    SequentialAnimation on opacity { running: root.recording; loops: Animation.Infinite; NumberAnimation { to: 0.25; duration: 600 } NumberAnimation { to: 1.0; duration: 600 } }
                }
                Text { text: "REC " + root.formatRecTime(root.recSeconds); font.family: Theme.fontFamily; font.pixelSize: 10; font.weight: Font.Bold; color: Theme.fg }
                Rectangle {
                    implicitWidth: 44; implicitHeight: 22; radius: 11; color: Theme.error
                    Text { anchors.centerIn: parent; text: "STOP"; font.family: Theme.fontFamily; font.pixelSize: 9; font.weight: Font.Bold; color: Theme.fgError }
                    MouseArea {
                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                        onClicked: { recStartProc.command = [root.homeDir + "/.config/quickshell/my-shell/scripts/record.sh", "stop"]; recStartProc.running = true; }
                    }
                }
            }
        }
    }

    PanelWindow {
        visible: root.studioOpen
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "my-shell-capture-studio"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
        exclusionMode: ExclusionMode.Ignore
        anchors { top: true; bottom: true; left: true; right: true }
        color: "transparent"

        Rectangle {
            anchors.fill: parent
            color: Qt.rgba(0, 0, 0, 0.62)
            MouseArea { anchors.fill: parent; onClicked: root.closeStudio() }
        }

        Item {
            anchors.fill: parent
            focus: root.studioOpen
            Keys.onEscapePressed: root.closeStudio()
        }

        Rectangle {
            anchors.centerIn: parent
            width: Math.min(940, parent.width - 56)
            height: Math.min(640, parent.height - 64)
            radius: Theme.radiusXl
            color: Qt.rgba(Theme.surfaceContainerLowest.r, Theme.surfaceContainerLowest.g, Theme.surfaceContainerLowest.b, 0.98)
            border.width: 1
            border.color: root.statusPulse ? Theme.primary : Theme.borderStrong
            clip: true

            scale: root.studioOpen ? 1.0 : 0.92
            Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutBack } }

            MouseArea { anchors.fill: parent }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 16
                spacing: 12

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Text {
                        text: root.isVideoMode ? "󰕧  RECORDING PREVIEW" : "󰄀  CAPTURE STUDIO"
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                        font.weight: Font.Bold
                        font.letterSpacing: 1.2
                        color: Theme.primary
                    }

                    Rectangle {
                        visible: root.statusText !== ""
                        implicitWidth: statusLbl.implicitWidth + 18
                        implicitHeight: 24
                        radius: 12
                        color: Theme.primary
                        scale: root.statusPulse ? 1.08 : 1.0
                        Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                        Text {
                            id: statusLbl
                            anchors.centerIn: parent
                            text: root.statusText
                            font.family: Theme.fontFamily
                            font.pixelSize: 9
                            font.weight: Font.Bold
                            color: Theme.fgPrimary
                        }
                    }

                    Item { Layout.fillWidth: true }

                    Rectangle {
                        implicitWidth: 68; implicitHeight: 28; radius: 14
                        color: Theme.surfaceContainerHigh; border.width: 1; border.color: Theme.border
                        Text { anchors.centerIn: parent; text: "Discard"; font.family: Theme.fontFamily; font.pixelSize: 10; color: Theme.fgMuted }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.closeStudio() }
                    }
                }

                Item {
                    id: previewStage
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true

                    Rectangle { anchors.fill: parent; radius: Theme.radiusMd; color: Theme.surfaceContainerLow; border.width: 1; border.color: Theme.border }

                    Image {
                        id: previewImg
                        anchors.fill: parent
                        anchors.margins: 6
                        fillMode: Image.PreserveAspectFit
                        cache: false
                        source: root.isVideoMode
                            ? (root.videoThumbPath ? ("file://" + root.videoThumbPath + "?t=" + root.imgReloadTick) : "")
                            : (root.previewPath ? ("file://" + root.previewPath + "?t=" + root.imgReloadTick) : "")
                    }

                    Canvas {
                        id: doodleCanvas
                        visible: !root.isVideoMode
                        anchors.fill: parent
                        onPaint: {
                            const ctx = getContext("2d");
                            ctx.clearRect(0, 0, width, height);
                            ctx.lineCap = "round";
                            ctx.lineJoin = "round";
                            const all = root.currentStroke ? root.strokes.concat([root.currentStroke]) : root.strokes;
                            for (let s = 0; s < all.length; s++) {
                                const st = all[s];
                                if (!st.pts || st.pts.length < 2) continue;
                                ctx.strokeStyle = st.color;
                                ctx.lineWidth = st.size;
                                ctx.beginPath();
                                ctx.moveTo(st.pts[0].x, st.pts[0].y);
                                for (let i = 1; i < st.pts.length; i++)
                                    ctx.lineTo(st.pts[i].x, st.pts[i].y);
                                ctx.stroke();
                            }
                        }
                    }

                    Item {
                        visible: !root.isVideoMode && root.hasCrop
                        x: root.cropX; y: root.cropY; width: root.cropW; height: root.cropH

                        Rectangle {
                            anchors.fill: parent
                            color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.12)
                            border.width: 2
                            border.color: Theme.primary
                        }

                        Rectangle { x: parent.width / 3; y: 0; width: 1; height: parent.height; color: Qt.rgba(1, 1, 1, 0.5) }
                        Rectangle { x: (parent.width * 2) / 3; y: 0; width: 1; height: parent.height; color: Qt.rgba(1, 1, 1, 0.5) }
                        Rectangle { x: 0; y: parent.height / 3; width: parent.width; height: 1; color: Qt.rgba(1, 1, 1, 0.5) }
                        Rectangle { x: 0; y: (parent.height * 2) / 3; width: parent.width; height: 1; color: Qt.rgba(1, 1, 1, 0.5) }

                        Rectangle { x: -3; y: -3; width: 10; height: 10; radius: 2; color: Theme.primary }
                        Rectangle { anchors.right: parent.right; anchors.rightMargin: -3; y: -3; width: 10; height: 10; radius: 2; color: Theme.primary }
                        Rectangle { x: -3; anchors.bottom: parent.bottom; anchors.bottomMargin: -3; width: 10; height: 10; radius: 2; color: Theme.primary }
                        Rectangle { anchors.right: parent.right; anchors.rightMargin: -3; anchors.bottom: parent.bottom; anchors.bottomMargin: -3; width: 10; height: 10; radius: 2; color: Theme.primary }
                    }

                    MouseArea {
                        anchors.fill: parent
                        enabled: !root.isVideoMode && (root.toolMode === "doodle" || root.toolMode === "crop")
                        cursorShape: root.toolMode === "crop" ? Qt.CrossCursor : Qt.PointingHandCursor
                        onPressed: mouse => {
                            if (root.toolMode === "doodle") {
                                root.currentStroke = { color: String(root.inkColor), size: root.brushSize, pts: [{ x: mouse.x, y: mouse.y }] };
                                doodleCanvas.requestPaint();
                            } else if (root.toolMode === "crop") {
                                const h = 16;
                                if (root.hasCrop && Math.abs(mouse.x - root.cropX) <= h && Math.abs(mouse.y - root.cropY) <= h) {
                                    root._resizeCorner = "nw"; root._movingCrop = false;
                                } else if (root.hasCrop && Math.abs(mouse.x - (root.cropX + root.cropW)) <= h && Math.abs(mouse.y - root.cropY) <= h) {
                                    root._resizeCorner = "ne"; root._movingCrop = false;
                                } else if (root.hasCrop && Math.abs(mouse.x - root.cropX) <= h && Math.abs(mouse.y - (root.cropY + root.cropH)) <= h) {
                                    root._resizeCorner = "sw"; root._movingCrop = false;
                                } else if (root.hasCrop && Math.abs(mouse.x - (root.cropX + root.cropW)) <= h && Math.abs(mouse.y - (root.cropY + root.cropH)) <= h) {
                                    root._resizeCorner = "se"; root._movingCrop = false;
                                } else if (root.hasCrop && mouse.x >= root.cropX && mouse.x <= root.cropX + root.cropW && mouse.y >= root.cropY && mouse.y <= root.cropY + root.cropH) {
                                    root._resizeCorner = ""; root._movingCrop = true;
                                    root._moveOffX = mouse.x - root.cropX;
                                    root._moveOffY = mouse.y - root.cropY;
                                } else {
                                    root._resizeCorner = ""; root._movingCrop = false;
                                    root._dragStartX = mouse.x;
                                    root._dragStartY = mouse.y;
                                    root.cropX = mouse.x; root.cropY = mouse.y;
                                    root.cropW = 0; root.cropH = 0;
                                    root.hasCrop = true;
                                }
                            }
                        }
                        onPositionChanged: mouse => {
                            if (root.toolMode === "doodle" && root.currentStroke) {
                                root.currentStroke.pts.push({ x: mouse.x, y: mouse.y });
                                doodleCanvas.requestPaint();
                            } else if (root.toolMode === "crop" && pressed) {
                                const mx = Math.max(0, Math.min(width, mouse.x));
                                const my = Math.max(0, Math.min(height, mouse.y));
                                if (root._resizeCorner === "nw") {
                                    const r = root.cropX + root.cropW; const b = root.cropY + root.cropH;
                                    root.cropX = Math.min(r - 20, mx); root.cropY = Math.min(b - 20, my);
                                    root.cropW = r - root.cropX; root.cropH = b - root.cropY;
                                } else if (root._resizeCorner === "ne") {
                                    const b = root.cropY + root.cropH;
                                    root.cropY = Math.min(b - 20, my);
                                    root.cropW = Math.max(20, mx - root.cropX); root.cropH = b - root.cropY;
                                } else if (root._resizeCorner === "sw") {
                                    const r = root.cropX + root.cropW;
                                    root.cropX = Math.min(r - 20, mx);
                                    root.cropW = r - root.cropX; root.cropH = Math.max(20, my - root.cropY);
                                } else if (root._resizeCorner === "se") {
                                    root.cropW = Math.max(20, mx - root.cropX);
                                    root.cropH = Math.max(20, my - root.cropY);
                                } else if (root._movingCrop) {
                                    root.cropX = Math.max(0, Math.min(width - root.cropW, mx - root._moveOffX));
                                    root.cropY = Math.max(0, Math.min(height - root.cropH, my - root._moveOffY));
                                } else {
                                    root.cropX = Math.min(root._dragStartX, mx);
                                    root.cropY = Math.min(root._dragStartY, my);
                                    root.cropW = Math.abs(mx - root._dragStartX);
                                    root.cropH = Math.abs(my - root._dragStartY);
                                }
                            }
                        }
                        onReleased: {
                            root._movingCrop = false; root._resizeCorner = "";
                            if (root.toolMode === "doodle" && root.currentStroke) {
                                const next = root.strokes.slice();
                                next.push(root.currentStroke);
                                root.strokes = next;
                                root.currentStroke = null;
                                doodleCanvas.requestPaint();
                            }
                        }
                    }

                    Rectangle {
                        visible: root.isVideoMode
                        anchors.centerIn: parent
                        width: 64; height: 64; radius: 32
                        color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.92)
                        Text { anchors.centerIn: parent; text: "▶"; font.pixelSize: 24; color: Theme.fgPrimary }
                        MouseArea {
                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            onClicked: { if (root.videoPath) { openProc.command = ["mpv", root.videoPath]; openProc.running = true; } }
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    visible: !root.isVideoMode

                    Rectangle {
                        implicitWidth: 68; implicitHeight: 32; radius: 16
                        color: root.toolMode === "crop" ? Theme.primaryContainer : Theme.surfaceContainerHigh
                        border.width: 1; border.color: root.toolMode === "crop" ? Theme.primary : Theme.border
                        Text { anchors.centerIn: parent; text: "󰩬 Crop"; font.family: Theme.fontFamily; font.pixelSize: 10; color: root.toolMode === "crop" ? Theme.fgPrimaryContainer : Theme.fg }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.toolMode = (root.toolMode === "crop" ? "none" : "crop") }
                    }

                    Rectangle {
                        visible: root.toolMode === "crop" && root.hasCrop
                        implicitWidth: 90; implicitHeight: 32; radius: 16; color: Theme.primary
                        Text { anchors.centerIn: parent; text: "Apply Crop"; font.family: Theme.fontFamily; font.pixelSize: 10; font.weight: Font.Bold; color: Theme.fgPrimary }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.applyCrop() }
                    }

                    Rectangle {
                        implicitWidth: 78; implicitHeight: 32; radius: 16
                        color: root.toolMode === "doodle" ? Theme.primaryContainer : Theme.surfaceContainerHigh
                        border.width: 1; border.color: root.toolMode === "doodle" ? Theme.primary : Theme.border
                        Text { anchors.centerIn: parent; text: "󰏫 Doodle"; font.family: Theme.fontFamily; font.pixelSize: 10; color: root.toolMode === "doodle" ? Theme.fgPrimaryContainer : Theme.fg }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.toolMode = (root.toolMode === "doodle" ? "none" : "doodle") }
                    }

                    Row {
                        visible: root.toolMode === "doodle"
                        spacing: 6
                        Repeater {
                            model: [Theme.primary, "#ffffff", "#ff5252", "#ffd740"]
                            Rectangle {
                                required property color modelData
                                width: 20; height: 20; radius: 10; color: modelData
                                border.width: root.inkColor === modelData ? 2 : 1
                                border.color: root.inkColor === modelData ? Theme.fg : Theme.border
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.inkColor = parent.modelData }
                            }
                        }
                    }

                    Rectangle {
                        visible: root.toolMode === "doodle" && root.strokes.length > 0
                        implicitWidth: 52; implicitHeight: 28; radius: 14; color: Theme.surfaceContainerHigh
                        Text { anchors.centerIn: parent; text: "Undo"; font.family: Theme.fontFamily; font.pixelSize: 9; color: Theme.fg }
                        MouseArea {
                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            onClicked: { const c = root.strokes.slice(); c.pop(); root.strokes = c; doodleCanvas.requestPaint(); }
                        }
                    }

                    Rectangle {
                        implicitWidth: 96; implicitHeight: 32; radius: 16
                        color: Theme.surfaceContainerHigh; border.width: 1; border.color: Theme.border
                        Text { anchors.centerIn: parent; text: "󰑋 Rec Region"; font.family: Theme.fontFamily; font.pixelSize: 9; color: Theme.error }
                        MouseArea {
                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            onClicked: { root.closeStudio(); recStartProc.command = [root.homeDir + "/.config/quickshell/my-shell/scripts/record.sh", "region"]; recStartProc.running = true; }
                        }
                    }

                    Item { Layout.fillWidth: true }

                    Rectangle {
                        implicitWidth: 96; implicitHeight: 34; radius: 17
                        color: Theme.primaryContainer; border.width: 1; border.color: Theme.primary
                        Text { anchors.centerIn: parent; text: "󰅌  Copy"; font.family: Theme.fontFamily; font.pixelSize: 10; font.weight: Font.Bold; color: Theme.fgPrimaryContainer }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.copyFlattened() }
                    }

                    Rectangle {
                        implicitWidth: 96; implicitHeight: 34; radius: 17; color: Theme.primary
                        Text { anchors.centerIn: parent; text: "󰆓  Save"; font.family: Theme.fontFamily; font.pixelSize: 10; font.weight: Font.Bold; color: Theme.fgPrimary }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.saveFlattened() }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    visible: root.isVideoMode

                    Rectangle {
                        implicitWidth: 96; implicitHeight: 34; radius: 17
                        color: Theme.surfaceContainerHigh; border.width: 1; border.color: Theme.border
                        Text { anchors.centerIn: parent; text: "▶  Play"; font.family: Theme.fontFamily; font.pixelSize: 10; color: Theme.fg }
                        MouseArea {
                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            onClicked: { if (root.videoPath) { openProc.command = ["mpv", root.videoPath]; openProc.running = true; } }
                        }
                    }

                    Item { Layout.fillWidth: true }

                    Rectangle {
                        implicitWidth: 112; implicitHeight: 34; radius: 17; color: Theme.primary
                        Text { anchors.centerIn: parent; text: "󰆓  Save Video"; font.family: Theme.fontFamily; font.pixelSize: 10; font.weight: Font.Bold; color: Theme.fgPrimary }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.saveVideo() }
                    }
                }
            }
        }
    }
}
