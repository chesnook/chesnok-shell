import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire

// Ekran yozish (wf-recorder + slurp)
Scope {
    id: rec
    readonly property bool active: proc.running
    property int seconds: 0
    property bool stopping: false
    property string file: ""
    readonly property string time: Math.floor(seconds / 60) + ":" + String(seconds % 60).padStart(2, "0")

    function notify(title, body) { Quickshell.execDetached(["notify-send", "-a", Tr.t("Ekran"), title, body]) }
    function start(region) {
        if (proc.running || pick.running) return
        const sink = Pipewire.defaultAudioSink?.name
        pick.region = region
        // $1 = hudud tanlash kerakmi, $2 = ovoz manbasi
        proc.args = [region ? "1" : "", sink ? sink + ".monitor" : ""]
        if (region) pick.running = true
        else delay.restart()
    }
    function stop() {
        if (!proc.running) return
        stopping = true
        proc.signal(2)   // SIGINT: fayl to'g'ri yopiladi
    }

    // panel yopilib ulgursin
    Timer { id: delay; interval: 600; onTriggered: proc.begin("") }
    Process {
        id: pick
        property bool region: false
        command: ["slurp"]
        stdout: StdioCollector { id: area }
        onExited: (code) => {
            if (code === 0) proc.begin(area.text.trim())
            else if (code !== 1) rec.notify(Tr.t("Yozib bo'lmadi"), Tr.t("slurp o'rnatilganini tekshiring"))
        }
    }
    Process {
        id: proc
        property var args: []
        function begin(geometry) {
            const dir = Quickshell.env("HOME") + "/Videos/Recordings"
            rec.file = dir + "/" + Qt.formatDateTime(new Date(), "yyyy-MM-dd_HH-mm-ss") + ".mp4"
            rec.seconds = 0; rec.stopping = false
            command = ["sh", "-c", `
                mkdir -p "$(dirname "$1")"
                file=$1; geometry=$2; audio=$3
                # GPU enkoder bo'lsa o'shani ishlatamiz, CPU bo'sh qoladi
                ok() { ffmpeg -hide_banner -loglevel quiet "$@" -frames:v 1 -f null - </dev/null; }
                src="-f lavfi -i color=s=640x480"
                dev=/dev/dri/renderD128
                if ok -vaapi_device $dev $src -vf format=nv12,hwupload -c:v h264_vaapi; then
                    set -- -c h264_vaapi -d $dev -F scale_vaapi=format=nv12
                elif ok $src -c:v h264_nvenc; then
                    set -- -c h264_nvenc -x yuv420p
                else
                    set -- -c libx264 -x yuv420p -p preset=ultrafast -p crf=26
                fi
                set -- "$@" -f "$file" -r 30
                [ -n "$audio" ] && set -- "$@" "--audio=$audio"
                if [ -n "$geometry" ]; then
                    # enkoderlar toq o'lchamni qabul qilmaydi
                    size=\${geometry#* }; w=\${size%x*}; h=\${size#*x}
                    set -- "$@" -g "\${geometry% *} $((w / 2 * 2))x$((h / 2 * 2))"
                else
                    out=$(niri msg --json focused-output | sed -n 's/^{"name":"\\([^"]*\\)".*/\\1/p')
                    [ -n "$out" ] && set -- "$@" -o "$out"
                fi
                exec nice -n 5 wf-recorder "$@"`, "sh", rec.file, geometry, args[1]]
            running = true
        }
        onExited: (code) => {
            if (rec.stopping || code === 0) rec.notify(Tr.t("Video saqlandi"), rec.file)
            else rec.notify(Tr.t("Yozib bo'lmadi"), Tr.t("wf-recorder xatosi (kod ") + code + ")")
        }
    }
    Timer { interval: 1000; repeat: true; running: rec.active; onTriggered: rec.seconds++ }

    // klaviaturaga: qs -c chesnok-shell ipc call record toggle
    IpcHandler {
        target: "record"
        function toggle(): void { rec.active ? rec.stop() : rec.start(false) }
    }
}
