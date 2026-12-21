import QtQuick
import Quickshell
import Quickshell.Io
import ".."

// VPNs through the shared vpn.sh: openfortivpn@<name> for each
// /etc/openfortivpn/<name>.conf (polkit rule, notifications, and on macOS it
// runs the tunnel itself), plus Mullvad when its CLI is installed.
// Click drops down a card with an Off/On switch per VPN.
Stat {
    id: vpn
    visible: vpns.length > 0

    // [{ name, state }]; state = vpn.sh status: active / activating /
    // deactivating / inactive / failed. Missing ones aren't listed.
    property var vpns: []
    readonly property var up: vpns.filter(v => v.state === "active")
    readonly property bool connected: up.length > 0
    // Type=notify, so the unit sits in "activating" for the whole handshake.
    readonly property bool busy: connect.running || Sys.vpnToggling
        || vpns.some(v => v.state === "activating" || v.state === "deactivating")
    readonly property string script: Quickshell.env("HOME") + "/.config/scripts/vpn.sh"

    function label(n) { return n === "mullvad" ? "Mullvad" : n.charAt(0).toUpperCase() + n.slice(1); }

    // Off/On for one VPN. Off while connecting cancels; it runs on its own
    // process so it isn't stuck behind the blocking connect.
    function set(v, on) {
        const busyHere = v.state === "activating" || v.state === "deactivating";
        if (on && (v.state === "active" || busyHere || connect.running)) return;
        if (!on && v.state !== "active" && v.state !== "activating") return;
        const p = on ? connect : quick;
        p.command = ["sh", vpn.script, "toggle", v.name];
        p.running = true;
        kick.restart();
    }

    Process {
        id: probe
        command: ["sh", "-c", 'for f in /etc/openfortivpn/*.conf; do [ -e "$f" ] || continue; n=$(basename "$f" .conf); [ "$n" = config ] && continue; echo "$n $(sh "$0" status "$n")"; done; echo "mullvad $(sh "$0" status mullvad)"', vpn.script]
        stdout: StdioCollector {
            onStreamFinished: vpn.vpns = text.split("\n").filter(l => l).map(l => {
                const [name, state] = l.split(" ");
                return { name: name, state: state };
            }).filter(v => v.state !== "missing")
        }
    }

    // Blocks until up or failed (vpn.sh gives up instead of letting it retry).
    Process { id: connect; onExited: probe.running = true }
    Process { id: quick; onExited: probe.running = true }
    // Poll fast for a few seconds after a click, before the state flips.
    Timer { id: kick; interval: 4000 }

    Component.onCompleted: probe.running = true
    // 10s at rest; 500ms while a connect/disconnect is in flight.
    Timer { running: true; interval: vpn.busy || kick.running ? 500 : 10000; repeat: true; onTriggered: probe.running = true }
    Connections {
        target: Sys
        function onVpnTogglingChanged() { probe.running = true; }
    }

    // openfortivpn brings ppp0 up/down and Mullvad its wg tunnel; any link
    // change re-probes at once. macOS has no ip(8); its routing socket reports
    // the same link changes (RTM_IF* lines, among route and ARP noise).
    Process {
        id: linkMonitor
        readonly property bool mac: Qt.platform.os === "osx"
        running: vpn.visible
        command: mac ? ["route", "-n", "monitor"] : ["ip", "-o", "monitor", "link"]
        stdout: SplitParser {
            onRead: data => {
                if (!linkMonitor.mac || data.startsWith("RTM_IF")) probe.running = true;
            }
        }
    }

    // cod-loading spinning while busy, oct-shield_check when up, cod-shield when down
    icon: busy ? "\ueb19" : connected ? "\uf510" : "\ueb53"
    iconColor: busy ? Theme.accent : connected ? Theme.iconOn : Theme.iconDim
    spinning: busy
    value: busy ? "VPN…" : connected ? up.map(v => label(v.name)).join(" + ") : ""
    valueColor: Theme.accent

    detailsTitle: "VPN"
    details: {
        const words = { active: "connected", activating: "connecting\u2026 (Off cancels)",
            deactivating: "disconnecting\u2026", inactive: "off", failed: "failed" };
        const r = [];
        for (const v of vpns) {
            r.push({ h: label(v.name) + (v.name === "mullvad" ? "" : "  \u00b7  work") },
                { k: "VPN", buttons: [
                    { icon: "\ueb53", label: "Off", on: v.state === "inactive" || v.state === "failed", act: () => vpn.set(v, false) },
                    { icon: "\uf510", label: "On", on: v.state === "active", act: () => vpn.set(v, true) },
                ] },
                { k: "State", v: words[v.state] ?? v.state,
                  c: v.state === "active" ? Theme.accent : v.state === "failed" ? Theme.red : Theme.subtext0 });
        }
        if (Hw.vpnIf.length) r.push({ h: "Tunnel" }, { k: Hw.vpnIf[0], v: Hw.vpnIf[1] });
        return r;
    }
}
