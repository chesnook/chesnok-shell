pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: theme
    property string wallpaper: ""

    // "" = pywal (wallpaper ranglari), aks holda preset nomi
    property string preset: ""
    readonly property var presets: [
        { name: "Catppuccin Mocha", surface: "#1e1e2e", text: "#cdd6f4", accent: "#cba6f7" },
        { name: "Catppuccin Latte", surface: "#eff1f5", text: "#4c4f69", accent: "#8839ef" },
        { name: "Dracula", surface: "#282a36", text: "#f8f8f2", accent: "#bd93f9" },
        { name: "Nord", surface: "#2e3440", text: "#eceff4", accent: "#88c0d0" },
        { name: "Gruvbox Dark", surface: "#282828", text: "#ebdbb2", accent: "#fabd2f" },
        { name: "Gruvbox Light", surface: "#fbf1c7", text: "#3c3836", accent: "#af3a03" },
        { name: "Tokyo Night", surface: "#1a1b26", text: "#c0caf5", accent: "#7aa2f7" },
        { name: "Rosé Pine", surface: "#191724", text: "#e0def4", accent: "#ebbcba" },
        { name: "Rosé Pine Dawn", surface: "#faf4ed", text: "#575279", accent: "#286983" },
        { name: "Everforest", surface: "#2d353b", text: "#d3c6aa", accent: "#a7c080" },
        { name: "Kanagawa", surface: "#1f1f28", text: "#dcd7ba", accent: "#7e9cd8" },
        { name: "One Dark", surface: "#282c34", text: "#abb2bf", accent: "#61afef" },
        { name: "Solarized Dark", surface: "#002b36", text: "#93a1a1", accent: "#2aa198" },
        { name: "Monokai", surface: "#272822", text: "#f8f8f2", accent: "#a6e22e" },
        { name: "Ayu Dark", surface: "#0f1419", text: "#e6e1cf", accent: "#ffb454" },
        { name: "Matrix", surface: "#050a05", text: "#b6ffb6", accent: "#22dd55" }
    ]
    readonly property var current: presets.find(p => p.name === preset) || null

    function choose(name) { preset = name; store.setText(name) }

    FileView {
        id: store
        path: Quickshell.env("HOME") + "/.cache/quickshell-theme"
        printErrors: false
        onLoaded: theme.preset = text().trim()
    }

    // pywal yozgan ranglar (fayl bo'lmasa, standart palitra)
    property var wal: null
    readonly property color walBase: wal ? wal.colors.color4 : "#a8c7fa"
    readonly property color surface: current ? current.surface : wal ? wal.special.background : "#1b1b21"
    readonly property color text: current ? current.text : wal ? wal.special.foreground : "#e3e2e9"
    readonly property color base: current ? current.accent : walBase
    readonly property color accent: current ? base : Qt.hsla(Math.max(0, base.hslHue), base.hslSaturation, Math.max(0.68, base.hslLightness), 1)
    readonly property color onAccent: surface
    readonly property color error: surface.hslLightness > 0.5 ? "#b3261e" : "#ffb4ab"
    readonly property color chip: Qt.alpha(surface, 0.9)
    readonly property color glass: Qt.alpha(surface, Prefs.opacity)
    // Material 3 sirt bosqichlari: pastdan yuqoriga
    readonly property color container: Qt.tint(surface, Qt.alpha(base, 0.12))
    readonly property color containerHigh: Qt.tint(surface, Qt.alpha(base, 0.19))
    readonly property color containerHighest: Qt.tint(surface, Qt.alpha(base, 0.27))
    readonly property color hover: Qt.tint(surface, Qt.alpha(base, 0.38))
    readonly property color outline: Qt.alpha(text, 0.45)
    readonly property color subtext: Qt.alpha(text, 0.72)

    FileView {
        id: colors
        path: Quickshell.env("HOME") + "/.cache/wal/colors.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: { try { theme.wal = JSON.parse(text()) } catch (e) {} }
    }

    // Wallpaper o'zgarsa pywal'ni ishga tushiradi
    onWallpaperChanged: { apply.command = ["wal", "-i", wallpaper, "-n", "-q"]; apply.running = true }
    Process { id: apply; onExited: colors.reload() }

    // awww / swww / swaybg dan joriy rasmni aniqlaydi
    Process {
        id: find
        command: ["sh", "-c", "p=$( (awww query || swww query) 2>/dev/null | sed -n 's/.*image: //p' | head -n1); if [ -z \"$p\" ]; then pid=$(pgrep -n -x swaybg) && p=$(tr '\\0' '\\n' < /proc/$pid/cmdline | grep -A1 -x -e -i -e --image | tail -n1); fi; echo \"$p\""]
        stdout: StdioCollector { onStreamFinished: if (text.trim()) theme.wallpaper = text.trim() }
    }
    // tayyor mavzu tanlangan bo'lsa rasmni kuzatish shart emas
    Timer { interval: 60000; running: theme.preset === ""; repeat: true; triggeredOnStart: true; onTriggered: find.running = true }
}
