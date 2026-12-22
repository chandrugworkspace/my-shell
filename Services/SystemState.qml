pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower

Singleton {
    id: root

    readonly property bool hasBattery: UPower.displayDevice !== null && UPower.displayDevice.isPresent
    readonly property bool onBattery: UPower.onBattery
    readonly property int batteryPercent: {
        if (!root.hasBattery)
            return 100;
        const p = UPower.displayDevice.percentage;
        if (p <= 1.0)
            return Math.round(p * 100);
        return Math.round(p);
    }
    readonly property bool charging: root.hasBattery && (
        UPower.displayDevice.state === UPowerDeviceState.Charging ||
        UPower.displayDevice.state === UPowerDeviceState.PendingCharge
    )
    readonly property bool fullyCharged: root.hasBattery && UPower.displayDevice.state === UPowerDeviceState.FullyCharged
    readonly property bool lowBattery: root.hasBattery && !root.charging && root.batteryPercent <= 20

    property int cpuPercent: 0
    property int memPercent: 0
    property real memUsedGb: 0
    property real memTotalGb: 0
    property int tempC: 0
    property int batteryHealthPercent: 100

    property real _prevTotal: 0
    property real _prevIdle: 0

    function batteryIcon() {
        if (!root.hasBattery)
            return "󰚥";
        if (root.charging)
            return "󰂄";
        if (root.batteryPercent >= 90)
            return "󰁹";
        if (root.batteryPercent >= 70)
            return "󰂀";
        if (root.batteryPercent >= 50)
            return "󰁾";
        if (root.batteryPercent >= 30)
            return "󰁼";
        if (root.batteryPercent >= 15)
            return "󰁺";
        return "󰂃";
    }

    function refresh() {
        statsProc.running = true;
    }

    Timer {
        interval: 5000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }

    Process {
        id: statsProc
        command: [
            "sh", "-c",
            "head -n1 /proc/stat; echo '---'; grep -E '^(MemTotal|MemAvailable):' /proc/meminfo; echo '---'; for z in /sys/class/thermal/thermal_zone*; do t=$(cat \"$z/type\" 2>/dev/null); v=$(cat \"$z/temp\" 2>/dev/null); [ -n \"$v\" ] && echo \"$t:$v\"; done | head -n 6; echo '---'; f=$(cat /sys/class/power_supply/BAT*/energy_full /sys/class/power_supply/BAT*/charge_full 2>/dev/null | head -n1); d=$(cat /sys/class/power_supply/BAT*/energy_full_design /sys/class/power_supply/BAT*/charge_full_design 2>/dev/null | head -n1); echo \"$f:$d\""
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                const parts = text.split("---");
                if (parts.length >= 1) {
                    const line = parts[0].trim().split(/\s+/);
                    if (line.length >= 5 && line[0] === "cpu") {
                        let total = 0;
                        for (let i = 1; i < line.length; i++)
                            total += Number(line[i]) || 0;
                        const idle = (Number(line[4]) || 0) + (Number(line[5]) || 0);
                        if (root._prevTotal > 0) {
                            const dt = total - root._prevTotal;
                            const di = idle - root._prevIdle;
                            if (dt > 0)
                                root.cpuPercent = Math.max(0, Math.min(100, Math.round((1 - di / dt) * 100)));
                        }
                        root._prevTotal = total;
                        root._prevIdle = idle;
                    }
                }
                if (parts.length >= 2) {
                    let memTotal = 0;
                    let memAvail = 0;
                    const lines = parts[1].trim().split("\n");
                    for (let i = 0; i < lines.length; i++) {
                        const m = lines[i].match(/^(MemTotal|MemAvailable):\s+(\d+)/);
                        if (!m)
                            continue;
                        if (m[1] === "MemTotal")
                            memTotal = Number(m[2]);
                        else
                            memAvail = Number(m[2]);
                    }
                    if (memTotal > 0) {
                        const used = memTotal - memAvail;
                        root.memPercent = Math.round((used / memTotal) * 100);
                        root.memUsedGb = Math.round((used / 1048576) * 10) / 10;
                        root.memTotalGb = Math.round((memTotal / 1048576) * 10) / 10;
                    }
                }
                if (parts.length >= 3) {
                    let best = 0;
                    const lines = parts[2].trim().split("\n");
                    for (let i = 0; i < lines.length; i++) {
                        const idx = lines[i].indexOf(":");
                        if (idx < 0)
                            continue;
                        const raw = Number(lines[i].slice(idx + 1));
                        if (!isNaN(raw) && raw > 0) {
                            const c = raw > 1000 ? Math.round(raw / 1000) : Math.round(raw);
                            if (c > best && c < 130)
                                best = c;
                        }
                    }
                    if (best > 0)
                        root.tempC = best;
                }
                if (parts.length >= 4) {
                    const hb = parts[3].trim().split(':');
                    if (hb.length === 2) {
                        const full = Number(hb[0]) || 0;
                        const design = Number(hb[1]) || 0;
                        if (full > 0 && design > 0)
                            root.batteryHealthPercent = Math.max(0, Math.min(100, Math.round((full / design) * 100)));
                    }
                }
            }
        }
    }

    property int _savedKbdBrightness: 100
    property bool _kbdRuleInitialized: false

    function setKbdBacklight(pct) {
        const clamped = Math.max(0, Math.min(100, Math.round(pct)));
        Config.kbdBacklightLevel = clamped;
        Config.save();
        kbdProc.command = ["sh", "-c", "brightnessctl --device='asus::kbd_backlight' set " + clamped + "% >/dev/null 2>&1 || true"];
        kbdProc.running = false;
        kbdProc.running = true;
    }

    function applyKbdBacklightForPower(isOnBattery) {
        if (isOnBattery && Config.kbdAutoOffOnBattery) {
            kbdProc.command = ["sh", "-c", "brightnessctl --device='asus::kbd_backlight' set 0 >/dev/null 2>&1 || true"];
        } else {
            kbdProc.command = ["sh", "-c", "brightnessctl --device='asus::kbd_backlight' set " + Config.kbdBacklightLevel + "% >/dev/null 2>&1 || true"];
        }
        kbdProc.running = false;
        kbdProc.running = true;
    }

    onOnBatteryChanged: {
        root.applyKbdBacklightForPower(root.onBattery);
    }

    Component.onCompleted: {
        root._kbdRuleInitialized = true;
        root.applyKbdBacklightForPower(root.onBattery);
    }

    Process {
        id: kbdProc
    }
}
