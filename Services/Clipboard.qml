pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property bool available: false
    property var items: []
    property bool loading: false

    Component.onCompleted: checkProc.running = true

    function refresh() {
        if (!root.available) {
            checkProc.running = true;
            return;
        }
        if (!listProc.running) {
            root.loading = true;
            listProc.running = true;
        }
    }

    function copy(rawLine) {
        if (!root.available || !rawLine)
            return;
        copyProc.command = [
            "sh", "-c",
            "printf '%s\\n' \"$1\" | cliphist decode | wl-copy",
            "--", rawLine
        ];
        copyProc.running = true;
    }

    function remove(rawLine) {
        if (!root.available || !rawLine)
            return;
        delProc.command = [
            "sh", "-c",
            "printf '%s\\n' \"$1\" | cliphist delete",
            "--", rawLine
        ];
        delProc.running = true;
    }

    function wipe() {
        if (!root.available)
            return;
        wipeProc.running = true;
    }

    Process {
        id: checkProc
        command: ["sh", "-c", "command -v cliphist >/dev/null 2>&1"]
        onExited: (code, status) => {
            root.available = (code === 0);
            if (root.available)
                root.refresh();
        }
    }

    Process {
        id: listProc
        command: ["cliphist", "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.split("\n");
                const parsed = [];
                for (let i = 0; i < lines.length; i++) {
                    const line = lines[i];
                    if (!line || !line.trim())
                        continue;
                    const tabIdx = line.indexOf("\t");
                    const id = tabIdx >= 0 ? line.slice(0, tabIdx) : "";
                    const body = tabIdx >= 0 ? line.slice(tabIdx + 1) : line;
                    const isImg = body.indexOf("[[ binary data") === 0;
                    parsed.push({
                        raw: line,
                        id: id,
                        text: body,
                        isImage: isImg
                    });
                    if (parsed.length >= 120)
                        break;
                }
                root.items = parsed;
                root.loading = false;
            }
        }
        onExited: root.loading = false
    }

    Process {
        id: copyProc
    }

    Process {
        id: delProc
        onExited: root.refresh()
    }

    Process {
        id: wipeProc
        command: ["cliphist", "wipe"]
        onExited: root.refresh()
    }
}
