import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Bluetooth
import ".."

Stat {
    id: bt
    interactive: true

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool on: adapter?.enabled ?? false
    readonly property bool connected: Bluetooth.devices.values.some(d => d.connected)

    Process { id: proc }

    // fa-bluetooth
    icon: "\uf293"
    iconColor: !on ? Theme.iconDim : connected ? Theme.iconOn : Theme.iconMid

    clickHint: "click: devices"
    detailsTitle: "Bluetooth"
    details: {
        const r = [{ k: "Adapter", v: !adapter ? "none" : on ? (adapter.name || "on") : "off", c: on ? Theme.mainFg : Theme.subtext0 }];
        const devs = Bluetooth.devices.values.filter(d => d.connected);
        if (on) r.push({ h: devs.length ? "Connected" : "No devices connected" });
        for (const d of devs)
            r.push(d.batteryAvailable
                ? { k: d.name, v: `${Math.round(d.battery * 100)}% battery`, f: d.battery, c: d.battery < 0.2 ? Theme.crit : Theme.accent }
                : { k: d.name, v: "connected" });
        return r;
    }

    onClicked: mouse => {
        // launcher/BluetoothPicker.qml
        proc.command = [Sys.shellCommand, "-p", Quickshell.shellDir, "ipc", "call", "bluetooth", "toggle"];
        proc.running = true;
    }
}
