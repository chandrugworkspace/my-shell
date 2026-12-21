pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string homeDir: Quickshell.env("HOME")
    readonly property string starredPath: root.homeDir + "/.config/quickshell/my-shell/starred.json"
    readonly property string previewDir: "/tmp/my-shell-clip"

    property bool available: false
    property var items: []
    property var starredItems: []
    property bool loading: false

    Component.onCompleted: {
        mkdirProc.running = true;
        checkProc.running = true;
    }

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

    function copyStarred(entry) {
        if (!entry)
            return;
        if (root.available && entry.raw) {
            root.copy(entry.raw);
        } else if (entry.text && !entry.isImage) {
            copyTextProc.command = ["wl-copy", "--", entry.text];
            copyTextProc.running = true;
        }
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

    function isStarred(entry) {
        if (!entry)
            return false;
        const list = root.starredItems || [];
        for (let i = 0; i < list.length; i++) {
            if (entry.id && list[i].id === entry.id)
                return true;
            if (list[i].raw === entry.raw)
                return true;
        }
        return false;
    }

    function toggleStar(entry) {
        if (!entry)
            return;
        if (root.isStarred(entry)) {
            root.unstar(entry);
        } else {
            const copy = root.starredItems.slice();
            copy.unshift({
                id: entry.id || "",
                raw: entry.raw || "",
                text: entry.text || "",
                isImage: !!entry.isImage,
                previewPath: entry.previewPath || ""
            });
            root.starredItems = copy;
            root.saveStarred();
        }
    }

    function unstar(entry) {
        if (!entry)
            return;
        const next = [];
        for (let i = 0; i < root.starredItems.length; i++) {
            const cur = root.starredItems[i];
            const match = (entry.id && cur.id === entry.id) || (cur.raw === entry.raw);
            if (!match)
                next.push(cur);
        }
        root.starredItems = next;
        root.saveStarred();
    }

    function saveStarred() {
        starredFile.setText(JSON.stringify(root.starredItems, null, 2) + "\n");
    }

    function ensurePreview(entry) {
        if (!entry || !entry.isImage || !entry.id || !root.available)
            return;
        const outPath = root.previewDir + "/" + entry.id + ".png";
        decodeImgProc.command = [
            "sh", "-c",
            "mkdir -p \"$1\"; if [ ! -f \"$2\" ]; then printf '%s\\n' \"$3\" | cliphist decode > \"$2\"; fi",
            "--", root.previewDir, outPath, entry.raw
        ];
        decodeImgProc.running = false;
        decodeImgProc.running = true;
    }

    FileView {
        id: starredFile
        path: root.starredPath
        blockLoading: false
        watchChanges: false
        onLoaded: {
            try {
                const parsed = JSON.parse(starredFile.text());
                if (Array.isArray(parsed))
                    root.starredItems = parsed;
            } catch (e) {
            }
        }
        onLoadFailed: {
            root.starredItems = [];
            root.saveStarred();
        }
    }

    Process {
        id: mkdirProc
        command: ["mkdir", "-p", root.previewDir]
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
                    const previewPath = (isImg && id) ? (root.previewDir + "/" + id + ".png") : "";
                    parsed.push({
                        raw: line,
                        id: id,
                        text: body,
                        isImage: isImg,
                        previewPath: previewPath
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

    Process { id: copyProc }
    Process { id: copyTextProc }
    Process { id: decodeImgProc }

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
