pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Detailed hardware snapshot from scripts/hwstat (sysfs, hwmon, msi-ec,
// nvidia-smi when the dGPU is already awake). Feeds the bar's hover cards;
// Sys.qml stays the cheap source for the always-visible numbers.
Singleton {
    id: root

    // Raw key -> value map of the last run.
    property var d: ({})
    readonly property bool ready: Object.keys(d).length > 0

    // "a,b;c,d" -> [["a","b"],["c","d"]]
    function list(key) {
        const v = d[key];
        if (!v) return [];
        return v.split(";").filter(s => s !== "").map(s => s.split(","));
    }
    function fields(key) { return d[key] ? d[key].split(",") : []; }
    function num(key, i) { const f = fields(key); return f.length > (i ?? 0) ? Number(f[i ?? 0]) : NaN; }

    // Friendlier process names.
    function procName(n) {
        const map = { "Isolated Web Co": "firefox tab", "Web Content": "firefox tab",
                      "WebExtensions": "firefox ext", "RDD Process": "firefox media",
                      "Main": "game", "steamwebhelper": "steam web" };
        n = map[n] ?? n;
        return n.length > 16 ? n.slice(0, 15) + "…" : n;
    }

    // Value colour for a temperature: normal, warn, crit.
    function tempColor(t, warnAt, critAt) {
        return t >= critAt ? Theme.crit : t >= warnAt ? Theme.warn : Theme.accent;
    }
    function pctColor(p) { return p >= 90 ? Theme.crit : p >= 75 ? Theme.warn : Theme.accent; }
    function cap(s) { return s ? s[0].toUpperCase() + s.slice(1) : ""; }

    // Mode glyphs, shared by the bar and the card switches.
    readonly property var modeIcon: ({
        eco: "󰌪", comfort: "󰗑", turbo: "󱓞",   // msi-ec shift modes (md-leaf / scale_balance / rocket)
        saver: "󰌪", balanced: "󰗑", performance: "", // power profiles (cod-zap for performance)
        boost: "󰜗", fan: "󱑲",
        quiet: "󰖔", max: "󰈐"                          // game profiles: md-weather-night, md-fan                          // Cooler Boost (md-snowflake), md-fan outline
    })

    // Writes a msi-ec sysfs attribute (group-writable by wheel, see
    // ~/.config/msi-ec), then refreshes so the card shows the result.
    function ecWrite(attr, value) {
        writer.command = ["sh", "-c", `echo ${value} > /sys/devices/platform/msi-ec/${attr}`];
        writer.running = true;
    }
    Process { id: writer; onExited: if (!proc.running) proc.running = true }

    // Gaming cooling profile: quiet / balanced / max (see scripts/game-power).
    readonly property string gameProfile: d.game_profile ?? ""
    readonly property bool gameActive: d.game_active === "1"
    function setGameProfile(p) {
        writer.command = [Quickshell.env("HOME") + "/.config/scripts/game-power", "set", p];
        writer.running = true;
    }

    // ---- CPU ----
    readonly property string cpuModel: d.cpu_model ?? ""
    readonly property int threads: Number(d.cpu_threads ?? 0)
    readonly property var load: fields("load")
    readonly property int mhzAvg: num("cpu_mhz", 0)
    readonly property int mhzMax: num("cpu_mhz", 1)
    readonly property int cpuTemp: Number(d.cpu_temp ?? 0)
    readonly property var topCpu: list("top_cpu")

    // ---- Memory ----
    readonly property real memUsed: num("mem", 0)
    readonly property real memTotal: num("mem", 1)
    readonly property real memCache: num("mem", 2)
    readonly property real swapUsed: num("swap", 0)
    readonly property real swapTotal: num("swap", 1)
    readonly property var topMem: list("top_mem")
    readonly property int ramTemp: Number(d.ram_temp ?? 0)
    readonly property real diskUsed: num("disk", 0)
    readonly property real diskTotal: num("disk", 1)
    readonly property int nvmeTemp: Number(d.nvme_temp ?? 0)

    // ---- Cooling / EC ----
    readonly property var fans: fields("fans").map(Number)
    readonly property int fanMax: fans.length ? Math.max(...fans) : 0
    readonly property string ecShift: d.ec_shift ?? ""
    readonly property string ecFanMode: d.ec_fan_mode ?? ""
    readonly property bool coolerBoost: d.ec_boost === "on"
    readonly property var ecCpu: fields("ec_cpu").map(Number)   // [temp, fan %]
    readonly property var ecGpu: fields("ec_gpu").map(Number)

    // ---- GPUs ----
    readonly property bool hasDgpu: d.gpu_state !== undefined
    readonly property string gpuState: d.gpu_state ?? ""          // active | suspended
    readonly property bool gpuAwake: gpuState === "active"
    // Only present when the dGPU was busy for a whole interval (see hwstat).
    readonly property var gpu: fields("gpu")
    readonly property bool gpuLive: gpuAwake && gpu.length >= 13
    readonly property string gpuName: gpuLive ? gpu[0].replace("NVIDIA GeForce ", "").replace(" Laptop GPU", " Laptop") : "dGPU"
    readonly property int gpuUtil: gpuLive ? Number(gpu[1]) : 0
    readonly property int gpuTemp: gpuLive ? Math.round(Number(gpu[2])) : 0
    readonly property int gpuMhz: gpuLive ? Number(gpu[3]) : 0
    readonly property int gpuMhzMax: gpuLive ? Number(gpu[4]) : 0
    readonly property real gpuWatts: gpuLive ? Number(gpu[5]) : 0
    readonly property real gpuLimit: gpuLive ? Number(gpu[6]) : 0
    readonly property real gpuMemUsed: gpuLive ? Number(gpu[7]) / 1024 : 0
    readonly property real gpuMemTotal: gpuLive ? Number(gpu[8]) / 1024 : 0
    readonly property string gpuPstate: gpuLive ? gpu[9] : ""
    readonly property string gpuThrottle: !gpuLive ? ""
        : gpu[10] === "Active" ? "thermal" : gpu[11] === "Active" ? "hardware" : gpu[12] === "Active" ? "power cap" : "none"
    readonly property var gpuApps: list("gpu_apps")
    readonly property int igpuMhz: num("igpu_mhz", 0)
    readonly property int igpuMhzMax: num("igpu_mhz", 1)

    // ---- Network ----
    readonly property var net: fields("net")            // [iface, addr/cidr, gateway]
    readonly property var netRate: fields("net_rate").map(Number) // [rx B/s, tx B/s]
    readonly property var wifi: fields("wifi")          // [ssid, signal, tx Mbit/s, freq]
    readonly property int ethSpeed: Number(d.eth_speed ?? 0)
    readonly property var vpnIf: fields("vpn_if")       // [iface, addr]
    function rate(b) {
        return b >= 1048576 ? (b / 1048576).toFixed(1) + " MB/s"
             : b >= 1024 ? (b / 1024).toFixed(0) + " KB/s" : (b || 0) + " B/s";
    }

    // ---- Battery ----
    readonly property real batWatts: num("bat", 0)
    readonly property int batHealth: num("bat", 1)
    readonly property int batCycles: num("bat", 2)
    readonly property int batLimit: num("bat", 3)

    readonly property string uptime: d.uptime ?? ""
    readonly property string kernel: d.kernel ?? ""

    Process {
        id: proc
        command: [Quickshell.shellDir + "/scripts/hwstat"]
        stdout: StdioCollector {
            onStreamFinished: {
                const m = {};
                for (const line of text.split("\n")) {
                    const i = line.indexOf("=");
                    if (i > 0) m[line.slice(0, i)] = line.slice(i + 1);
                }
                root.d = m;
            }
        }
    }

    Timer {
        running: true
        interval: 4000
        repeat: true
        triggeredOnStart: true
        onTriggered: if (!proc.running) proc.running = true
    }
}
