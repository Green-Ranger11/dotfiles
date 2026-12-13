import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Networking
import ".."

Stat {
    id: net
    interactive: true

    readonly property var wifi: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var wired: Networking.devices.values.find(d => d.type === DeviceType.Wired) ?? null
    readonly property bool wiredUp: wired?.state === ConnectionState.Connected
    readonly property bool wifiUp: wifi?.state === ConnectionState.Connected
    readonly property int strength: wifi?.network?.signalStrength ?? 0

    Process { id: proc }

    // fa-ethernet when wired, cod-radio_tower on wifi
    icon: wiredUp ? "\uef44" : "\ueb34"
    iconColor: wiredUp || wifiUp ? Theme.iconOn : Theme.iconDim

    clickHint: "click: networks"
    detailsTitle: wiredUp ? "Ethernet" : wifiUp ? (wifi?.network?.name ?? "Wi-Fi") : "Offline"
    details: {
        const r = [];
        if (Hw.net.length) {
            r.push({ k: "Interface", v: Hw.net[0] });
            r.push({ k: "Address", v: Hw.net[1] || "\u2014" });
            r.push({ k: "Gateway", v: Hw.net[2] || "\u2014" });
            if (Hw.wifi.length && Hw.wifi[0]) {
                r.push({ k: "Signal", v: `${strength}%  \u00b7  ${Hw.wifi[1]}`, f: strength / 100 });
                r.push({ k: "Link", v: `${Hw.wifi[2]} Mbit/s  \u00b7  ${(Number(Hw.wifi[3]) / 1000).toFixed(1)} GHz` });
            } else if (Hw.ethSpeed > 0) {
                r.push({ k: "Link", v: Hw.ethSpeed >= 1000 ? `${Hw.ethSpeed / 1000} Gbit/s` : `${Hw.ethSpeed} Mbit/s` });
            }
            if (Hw.netRate.length) {
                r.push({ k: "Down", v: Hw.rate(Hw.netRate[0]) });
                r.push({ k: "Up", v: Hw.rate(Hw.netRate[1]) });
            }
        } else {
            r.push({ k: "State", v: "no connection", c: Theme.subtext0 });
        }
        return r;
    }

    onClicked: mouse => {
        // launcher/NetworkPicker.qml
        proc.command = [Sys.shellCommand, "-p", Quickshell.shellDir, "ipc", "call", "network", "toggle"];
        proc.running = true;
    }
}
