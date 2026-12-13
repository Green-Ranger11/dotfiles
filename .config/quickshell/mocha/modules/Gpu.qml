import QtQuick
import ".."

// Discrete GPU. Shows "off" while it's runtime-suspended (RTD3), load + temp
// while something is using it. Never wakes it: see scripts/hwstat.
Stat {
    visible: Hw.hasDgpu
    // cod-circuit_board (thin, matches oct-cpu / cod-server)
    icon: ""
    iconColor: !Hw.gpuAwake ? Theme.iconDim
        : Hw.gpuThrottle === "thermal" || Hw.gpuTemp >= 87 ? Theme.crit
        : Hw.gpuTemp >= 80 ? Theme.warn : Theme.iconOn
    value: !Hw.gpuAwake ? "off" : Hw.gpuLive ? `${Hw.gpuUtil}% ${Hw.gpuTemp}°` : "on"
    valueColor: !Hw.gpuAwake ? Theme.overlay0 : Hw.gpuTemp >= 80 ? Hw.tempColor(Hw.gpuTemp, 80, 87) : Theme.mainFg

    detailsTitle: Hw.gpuName
    details: {
        const r = [];
        if (!Hw.gpuAwake) {
            r.push({ k: "State", v: "asleep (saving power)", c: Theme.subtext0 });
        } else if (!Hw.gpuLive) {
            r.push({ k: "State", v: "waking / idle" });
        } else {
            const thr = Hw.gpuThrottle;
            r.push(
                { k: "Load", v: `${Hw.gpuUtil}%  ·  ${Hw.gpuPstate}`, f: Hw.gpuUtil / 100, c: Hw.pctColor(Hw.gpuUtil) },
                { k: "Temperature", v: `${Hw.gpuTemp}°C`, f: Hw.gpuTemp / 100, c: Hw.tempColor(Hw.gpuTemp, 80, 87) },
                { k: "Clock", v: `${Hw.gpuMhz} / ${Hw.gpuMhzMax} MHz`, f: Hw.gpuMhz / Math.max(1, Hw.gpuMhzMax) },
                { k: "Power", v: `${Hw.gpuWatts.toFixed(0)} / ${Hw.gpuLimit.toFixed(0)} W`, f: Hw.gpuWatts / Math.max(1, Hw.gpuLimit) },
                { k: "VRAM", v: `${Hw.gpuMemUsed.toFixed(1)} / ${Hw.gpuMemTotal.toFixed(0)} GB`, f: Hw.gpuMemUsed / Math.max(1, Hw.gpuMemTotal) },
                { k: "Throttle", v: thr, c: thr === "none" ? Theme.accent : thr === "power cap" ? Theme.subtext1 : Theme.crit });
            if (Hw.gpuApps.length) {
                r.push({ h: "Using it" });
                for (const [n, m] of Hw.gpuApps) r.push({ k: Hw.procName(n), v: m && m !== "[N/A]" ? `${m} MB` : "" });
            }
        }
        if (Hw.igpuMhzMax > 0) {
            r.push({ h: "Integrated GPU" });
            r.push({ k: "Clock", v: `${Hw.igpuMhz} / ${Hw.igpuMhzMax} MHz`, f: Hw.igpuMhz / Hw.igpuMhzMax });
        }
        return r;
    }
}
