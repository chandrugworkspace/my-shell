pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import ".."

Singleton {
    id: root

    readonly property string frameCachePath: "/tmp/my-shell-wall-frame.png"
    readonly property var videoExtensions: ["mp4", "webm", "mkv", "gif"]
    readonly property var imageExtensions: ["png", "jpg", "jpeg", "webp", "avif", "bmp"]

    property string currentPath: ""
    property string activeFramePath: ""
    property bool isApplying: false
    property string lastError: ""

    function extensionOf(path) {
        if (!path)
            return "";
        const idx = path.lastIndexOf(".");
        if (idx < 0)
            return "";
        return path.slice(idx + 1).toLowerCase();
    }

    function isVideo(path) {
        return root.videoExtensions.indexOf(root.extensionOf(path)) >= 0;
    }

    function isImage(path) {
        return root.imageExtensions.indexOf(root.extensionOf(path)) >= 0;
    }

    function apply(path) {
        if (!path)
            return;
        root.lastError = "";
        root.currentPath = path;
        root.isApplying = true;
        Config.wallpaperPath = path;
        Config.save();

        if (root.isVideo(path)) {
            mpvStopProc.command = ["pkill", "-9", "-x", "mpvpaper"];
            mpvStopProc.running = true;
        } else {
            mpvStopOnlyProc.command = ["pkill", "-9", "-x", "mpvpaper"];
            mpvStopOnlyProc.running = true;
            root.activeFramePath = path;
            if (Config.autoColorSync)
                root.extractColors(path);
            else
                root.isApplying = false;
        }
    }

    function startMpvpaper(path) {
        mpvStartProc.command = [
            "sh", "-c",
            "pkill -9 -x mpvpaper 2>/dev/null || true; sleep 0.08; exec mpvpaper -f -o \"no-audio loop hwdec=auto keepaspect=yes panscan=1.0\" ALL \"$1\"",
            "--", path
        ];
        mpvStartProc.running = true;
    }

    function extractVideoFrame(path) {
        frameProc.command = [
            "ffmpeg",
            "-y",
            "-i", path,
            "-frames:v", "1",
            "-q:v", "2",
            root.frameCachePath
        ];
        frameProc.running = true;
    }

    function extractColors(imagePath) {
        if (!imagePath) {
            root.isApplying = false;
            return;
        }
        Theme.dark = Config.colorMode !== "light";
        Theme.schemeType = Config.schemeType;
        matugenProc.command = [
            "matugen",
            "image",
            "--dry-run",
            "-j", "hex",
            "-m", Config.colorMode,
            "-t", Config.schemeType,
            "--source-color-index", "0",
            imagePath
        ];
        matugenProc.running = true;
    }

    function fallbackWallust(imagePath) {
        wallustProc.command = ["wallust", "run", "-q", "--skip-templates", imagePath];
        wallustProc.running = true;
    }

    function syncCurrent() {
        const path = Config.wallpaperPath;
        if (!path)
            return;
        root.currentPath = path;
        if (root.isVideo(path)) {
            root.startMpvpaper(path);
            if (Config.autoColorSync)
                root.extractVideoFrame(path);
        } else {
            mpvStopOnlyProc.command = ["pkill", "-9", "-x", "mpvpaper"];
            mpvStopOnlyProc.running = true;
            root.activeFramePath = path;
            if (Config.autoColorSync)
                root.extractColors(path);
        }
    }

    Connections {
        target: Config
        function onConfigLoaded() {
            root.syncCurrent();
        }
    }

    Process {
     id: mpvStopProc
     onExited: (code, status) => {
         root.startMpvpaper(root.currentPath);
         if (root.isVideo(root.currentPath) && Config.autoColorSync)
             root.extractVideoFrame(root.currentPath);
         else if (!Config.autoColorSync)
             root.isApplying = false;
     }
 }

    Process {
        id: mpvStopOnlyProc
    }

    Process {
        id: mpvStartProc
    }

    Process {
        id: frameProc
        onExited: (code, status) => {
            if (code === 0) {
                root.activeFramePath = root.frameCachePath;
                root.extractColors(root.frameCachePath);
            } else {
                root.lastError = "ffmpeg failed to extract frame";
                root.isApplying = false;
            }
        }
    }

    Process {
        id: matugenProc
        stdout: StdioCollector {
            onStreamFinished: {
                const raw = text.trim();
                if (!raw)
                    return;
                try {
                    const data = JSON.parse(raw);
                    if (data.colors) {
                        Theme.applyPalette(data.colors);
                        root.isApplying = false;
                        return;
                    }
                } catch (e) {
                    root.lastError = "matugen parse error";
                }
            }
        }
        onExited: (code, status) => {
            if (code !== 0)
                root.fallbackWallust(root.activeFramePath || root.currentPath);
            else
                root.isApplying = false;
        }
    }

    Process {
        id: wallustProc
        onExited: (code, status) => {
            root.isApplying = false;
            if (code !== 0)
                root.lastError = "Both matugen and wallust failed";
        }
    }
}
