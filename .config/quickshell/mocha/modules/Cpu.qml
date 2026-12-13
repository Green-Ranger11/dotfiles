import QtQuick
import Quickshell.Services.UPower
import ".."

// Load + package temperature. Hover: clocks, load average, power profile,
// busiest processes.
Stat {
    // oct-cpu
    icon: ""
    iconColor: Sys.temperature >= 90 ? Theme.crit : Sys.temperature >= 80 ? Theme.warn : Theme.iconOn
    value: `${Sys.cpu}% ${Sys.temperature}°`
    valueColor: Sys.temperature >= 80 ? Hw.tempColor(Sys.temperature, 80, 90) : Theme.mainFg

    detailsTitle: Hw.cpuModel || "CPU"
    details: {
        const r = [
            { k: "Load", v: `${Sys.cpu}%  ·  ${Hw.threads} threads`, f: Sys.cpu / 100, c: Hw.pctColor(Sys.cpu) },
            { k: "Temperature", v: `${Sys.temperature}°C`, f: Sys.temperature / 100, c: Hw.tempColor(Sys.temperature, 80, 90) },
            { k: "Clock", v: `${(Hw.mhzAvg / 1000).toFixed(1)} GHz avg  ·  ${(Hw.mhzMax / 1000).toFixed(1)} max` },
            { k: "Load avg", v: Hw.load.slice(0, 3).join("  ") },
            { k: "Governor", v: `${Hw.d.cpu_gov ?? "?"}  ·  EPP ${Hw.d.cpu_epp ?? "?"}` },
            { k: "Profile", buttons: [
                { icon: Hw.modeIcon.saver, label: "Saver", on: PowerProfiles.profile === PowerProfile.PowerSaver, act: () => PowerProfiles.profile = PowerProfile.PowerSaver },
                { icon: Hw.modeIcon.balanced, label: "Balanced", on: PowerProfiles.profile === PowerProfile.Balanced, act: () => PowerProfiles.profile = PowerProfile.Balanced },
                { icon: Hw.modeIcon.performance, label: "Perf", on: PowerProfiles.profile === PowerProfile.Performance, act: () => PowerProfiles.profile = PowerProfile.Performance },
            ] },
        ];
        if (Hw.topCpu.length) {
            r.push({ h: "Busiest" });
            for (const [n, p] of Hw.topCpu) r.push({ k: Hw.procName(n), v: `${Number(p).toFixed(0)}%` });
        }
        return r;
    }
}
