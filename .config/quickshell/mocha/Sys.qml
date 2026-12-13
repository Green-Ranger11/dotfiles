pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// CPU / memory / temperature, polled from procfs on one timer.
// Every 3s (waybar used 10s; too laggy for a load readout).
Singleton {
    id: root

    property int cpu: 0
    property int memory: 0
    property int temperature: 0

    // True while the network picker's vpn.sh runs, so the bar's VPN spinner
    // starts at once instead of waiting for the next systemd probe.
    property bool vpnToggling: false
    // Command that runs this shell, for IPC to it from widgets and pickers:
    // Quickshell's qs on Linux, Laumei on macOS.
    readonly property string shellCommand: Qt.platform.os === "osx" ? "laumei" : "qs"

    // The bar segment whose card was clicked open, or null. One at a time:
    // clicking another segment moves it there. Closes on a click anywhere
    // else unless pinLocked (the card's pin button) is set.
    property var openSeg: null
    property bool pinLocked: false
    function closeCard() { openSeg = null; pinLocked = false; }
    // Where the open card sits (screen + rect in that screen's coordinates),
    // so shell.qml's click catcher can leave a hole for it.
    property var openScreen: null
    property rect openRect: Qt.rect(0, 0, 0, 0)

    property var lastStat: null

    FileView { id: stat; path: "/proc/stat"; blockLoading: true }
    FileView { id: meminfo; path: "/proc/meminfo"; blockLoading: true }
    // thermal-zone 0 (same zone waybar read), or the hwmon Machine.qml names.
    FileView { id: thermal; path: Machine.tempPath; blockLoading: true }

    function sample() {
        stat.reload();
        meminfo.reload();
        thermal.reload();

        const cpuLine = stat.text().split("\n")[0].split(/\s+/).slice(1).map(Number);
        if (cpuLine.length > 4) {
            const idle = cpuLine[3] + cpuLine[4];
            const total = cpuLine.reduce((a, b) => a + b, 0);
            if (root.lastStat) {
                const dIdle = idle - root.lastStat.idle;
                const dTotal = total - root.lastStat.total;
                if (dTotal > 0) root.cpu = Math.round(100 * (dTotal - dIdle) / dTotal);
            }
            root.lastStat = { idle, total };
        }

        const mem = {};
        for (const line of meminfo.text().split("\n")) {
            const m = line.match(/^(\w+):\s+(\d+)/);
            if (m) mem[m[1]] = Number(m[2]);
        }
        if (mem.MemTotal) root.memory = Math.round(100 * (mem.MemTotal - mem.MemAvailable) / mem.MemTotal);

        root.temperature = Math.round(Number(thermal.text()) / 1000);
    }

    // First tick only seeds the CPU baseline, so take a second one quickly
    // instead of showing 0% for ten seconds.
    Timer {
        running: true
        interval: 1000
        onTriggered: root.sample()
    }

    Timer {
        running: true
        interval: 3000
        repeat: true
        triggeredOnStart: true
        onTriggered: root.sample()
    }
}
