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

    readonly property var bandLabels: ["60Hz", "170Hz", "350Hz", "1kHz", "3kHz", "6kHz", "16kHz"]
    readonly property var presetNames: ["Flat", "Bass", "Pop", "Rock", "Vocal", "Custom"]
    readonly property var presetValues: ({
        "Flat":  [0, 0, 0, 0, 0, 0, 0],
        "Bass":  [7, 6, 3, 0, -1, 0, 1],
        "Pop":   [-1, 2, 4, 5, 3, 1, -1],
        "Rock":  [5, 3, -1, -2, 2, 4, 6],
        "Vocal": [-2, -1, 1, 5, 5, 2, 0]
    })

    visible: win.shellRoot ? win.shellRoot.eqOpen : false

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "my-shell-equalizer"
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
            win.shellRoot.eqOpen = false;
    }

    function applyPreset(name) {
        Config.eqPreset = name;
        if (win.presetValues[name])
            Config.eqBands = win.presetValues[name].slice();
        Config.save();
        eqApplyTimer.restart();
    }

    function setBand(index, dbVal) {
        const clamped = Math.max(-12, Math.min(12, Math.round(dbVal)));
        const copy = (Config.eqBands && Config.eqBands.length === 7) ? Config.eqBands.slice() : [0, 0, 0, 0, 0, 0, 0];
        copy[index] = clamped;
        Config.eqBands = copy;
        Config.eqPreset = "Custom";
        Config.save();
        eqApplyTimer.restart();
    }

    function applyPipewireEq() {
        const b = (Config.eqBands && Config.eqBands.length === 7) ? Config.eqBands : [0, 0, 0, 0, 0, 0, 0];
        const home = Quickshell.env("HOME");
        eeProc.command = [
            home + "/.config/quickshell/my-shell/scripts/apply-eq.sh",
            String(Math.round(b[0])),
            String(Math.round(b[1])),
            String(Math.round(b[2])),
            String(Math.round(b[3])),
            String(Math.round(b[4])),
            String(Math.round(b[5])),
            String(Math.round(b[6]))
        ];
        eeProc.running = false;
        eeProc.running = true;
    }

    Timer {
        id: eqApplyTimer
        interval: 220
        onTriggered: win.applyPipewireEq()
    }

    Process { id: eeProc }

    onVisibleChanged: {
        if (win.visible)
            keyCatch.forceActiveFocus();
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
        anchors.left: parent.left
        anchors.topMargin: 50
        anchors.leftMargin: 10
        width: 390
        height: eqCol.implicitHeight + 28
        radius: Theme.radiusXl
        color: Qt.rgba(Theme.surfaceContainerLowest.r, Theme.surfaceContainerLowest.g, Theme.surfaceContainerLowest.b, 0.98)
        border.width: 1
        border.color: Theme.borderStrong

        scale: win.visible ? 1.0 : 0.94
        opacity: win.visible ? 1.0 : 0.0
        Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
        Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }

        MouseArea { anchors.fill: parent }

        ColumnLayout {
            id: eqCol
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: 16
            spacing: 12

            RowLayout {
                Layout.fillWidth: true
                Text {
                    text: "󰺢  Equalizer"
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                    font.weight: Font.Bold
                    color: Theme.primary
                    Layout.fillWidth: true
                }
                Text {
                    text: Config.eqPreset
                    font.family: Theme.fontFamily
                    font.pixelSize: 10
                    font.weight: Font.Bold
                    color: Theme.secondary
                }
            }

            Flow {
                Layout.fillWidth: true
                spacing: 6

                Repeater {
                    model: win.presetNames
                    Rectangle {
                        required property string modelData
                        readonly property bool sel: Config.eqPreset === modelData
                        implicitWidth: chipTxt.implicitWidth + 18
                        implicitHeight: 24
                        radius: 12
                        color: sel ? Theme.primary : Theme.surfaceContainerHigh
                        border.width: 1
                        border.color: sel ? Theme.primary : Theme.border

                        Text {
                            id: chipTxt
                            anchors.centerIn: parent
                            text: parent.modelData
                            font.family: Theme.fontFamily
                            font.pixelSize: 9
                            font.weight: parent.sel ? Font.Bold : Font.Medium
                            color: parent.sel ? Theme.fgPrimary : Theme.fg
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: win.applyPreset(parent.modelData)
                        }
                    }
                }
            }

            Rectangle { Layout.fillWidth: true; height: 1; color: Theme.border }

            RowLayout {
                Layout.fillWidth: true
                Layout.preferredHeight: 156
                spacing: 6

                Repeater {
                    model: 7

                    ColumnLayout {
                        id: bandCol
                        required property int index
                        readonly property real dbVal: (Config.eqBands && Config.eqBands.length === 7) ? Config.eqBands[index] : 0
                        readonly property real norm: (bandCol.dbVal + 12) / 24.0

                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: 4

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: (bandCol.dbVal > 0 ? "+" : "") + Math.round(bandCol.dbVal)
                            font.family: Theme.fontFamily
                            font.pixelSize: 9
                            color: bandCol.dbVal !== 0 ? Theme.primary : Theme.fgMuted
                        }

                        Item {
                            id: trackArea
                            Layout.fillHeight: true
                            Layout.preferredWidth: 26
                            Layout.alignment: Qt.AlignHCenter

                            Rectangle {
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: 6
                                height: parent.height
                                radius: 3
                                color: Theme.surfaceContainerHighest

                                Rectangle {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    y: parent.height * (1.0 - bandCol.norm)
                                    width: parent.width
                                    height: Math.max(0, parent.height - y)
                                    radius: 3
                                    color: Theme.primary
                                }
                            }

                            Rectangle {
                                anchors.horizontalCenter: parent.horizontalCenter
                                y: Math.max(0, Math.min(parent.height - height, parent.height * (1.0 - bandCol.norm) - height / 2))
                                width: 16
                                height: 10
                                radius: 5
                                color: Theme.fg
                                border.width: 2
                                border.color: Theme.primary
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: mouse => {
                                    const ratio = 1.0 - Math.max(0, Math.min(1, mouse.y / height));
                                    win.setBand(bandCol.index, (ratio * 24) - 12);
                                }
                                onPositionChanged: mouse => {
                                    if (pressed) {
                                        const ratio = 1.0 - Math.max(0, Math.min(1, mouse.y / height));
                                        win.setBand(bandCol.index, (ratio * 24) - 12);
                                    }
                                }
                            }
                        }

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: win.bandLabels[bandCol.index]
                            font.family: Theme.fontFamily
                            font.pixelSize: 8
                            color: Theme.fgMuted
                        }
                    }
                }
            }
        }
    }
}
