import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import ".."
import "../Services"

PanelWindow {
    id: win

    property var shellRoot: null
    property int viewYear: new Date().getFullYear()
    property int viewMonth: new Date().getMonth()

    readonly property var monthNames: [
        "January", "February", "March", "April", "May", "June",
        "July", "August", "September", "October", "November", "December"
    ]
    readonly property var dayHeaders: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]

    readonly property var calendarCells: {
        const first = new Date(win.viewYear, win.viewMonth, 1);
        const startOffset = (first.getDay() + 6) % 7;
        const daysInMonth = new Date(win.viewYear, win.viewMonth + 1, 0).getDate();
        const prevMonthDays = new Date(win.viewYear, win.viewMonth, 0).getDate();
        const now = new Date();
        const isCurrentMonth = now.getFullYear() === win.viewYear && now.getMonth() === win.viewMonth;
        const todayDate = now.getDate();

        const cells = [];
        for (let i = startOffset - 1; i >= 0; i--)
            cells.push({ day: prevMonthDays - i, inMonth: false, isToday: false });
        for (let d = 1; d <= daysInMonth; d++)
            cells.push({ day: d, inMonth: true, isToday: isCurrentMonth && d === todayDate });
        while (cells.length < 42)
            cells.push({ day: cells.length - startOffset - daysInMonth + 1, inMonth: false, isToday: false });
        return cells;
    }

    visible: win.shellRoot ? win.shellRoot.calendarOpen : false

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "my-shell-calendar"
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
            win.shellRoot.calendarOpen = false;
    }

    function prevMonth() {
        if (win.viewMonth === 0) {
            win.viewMonth = 11;
            win.viewYear -= 1;
        } else {
            win.viewMonth -= 1;
        }
    }

    function nextMonth() {
        if (win.viewMonth === 11) {
            win.viewMonth = 0;
            win.viewYear += 1;
        } else {
            win.viewMonth += 1;
        }
    }

    onVisibleChanged: {
        if (win.visible) {
            const now = new Date();
            win.viewYear = now.getFullYear();
            win.viewMonth = now.getMonth();
            keyCatch.forceActiveFocus();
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
        width: 310
        height: calCol.implicitHeight + 28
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
            id: calCol
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: 14
            spacing: 10

            RowLayout {
                Layout.fillWidth: true

                Rectangle {
                    width: 28; height: 28; radius: 14
                    color: pm.containsMouse ? Theme.surfaceContainerHighest : Theme.surfaceContainerHigh
                    Text { anchors.centerIn: parent; text: "‹"; font.family: Theme.fontFamily; font.pixelSize: 16; color: Theme.fg }
                    MouseArea { id: pm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: win.prevMonth() }
                }

                Text {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: win.monthNames[win.viewMonth] + " " + win.viewYear
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                    font.weight: Font.Bold
                    color: Theme.primary
                }

                Rectangle {
                    width: 28; height: 28; radius: 14
                    color: nm.containsMouse ? Theme.surfaceContainerHighest : Theme.surfaceContainerHigh
                    Text { anchors.centerIn: parent; text: "›"; font.family: Theme.fontFamily; font.pixelSize: 16; color: Theme.fg }
                    MouseArea { id: nm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: win.nextMonth() }
                }
            }

            GridLayout {
                Layout.fillWidth: true
                columns: 7
                columnSpacing: 4
                rowSpacing: 4

                Repeater {
                    model: win.dayHeaders
                    Text {
                        required property string modelData
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        text: modelData
                        font.family: Theme.fontFamily
                        font.pixelSize: 9
                        font.weight: Font.Bold
                        color: Theme.fgMuted
                    }
                }

                Repeater {
                    model: win.calendarCells
                    Rectangle {
                        required property var modelData
                        Layout.fillWidth: true
                        Layout.preferredHeight: 30
                        radius: 15
                        color: modelData.isToday ? Theme.primary : "transparent"

                        Text {
                            anchors.centerIn: parent
                            text: modelData.day
                            font.family: Theme.fontFamily
                            font.pixelSize: 10
                            font.weight: modelData.isToday ? Font.Bold : Font.Normal
                            color: modelData.isToday
                                ? Theme.fgPrimary
                                : (modelData.inMonth ? Theme.fg : Theme.fgMuted)
                            opacity: modelData.inMonth ? 1.0 : 0.35
                        }
                    }
                }
            }
        }
    }
}
