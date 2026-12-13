import QtQuick
import ".."

// RAM in use (GB). Hover: swap/zram, disk, temps, biggest processes.
Stat {
    // cod-server
    icon: ""
    iconColor: Sys.memory >= 90 ? Theme.crit : Sys.memory >= 80 ? Theme.warn : Theme.iconOn
    value: Hw.memTotal > 0 ? `${Hw.memUsed.toFixed(1)}G` : Sys.memory + "%"

    detailsTitle: "Memory & storage"
    details: {
        const r = [
            { k: "RAM", v: `${Hw.memUsed.toFixed(1)} / ${Hw.memTotal.toFixed(0)} GB  ·  ${Sys.memory}%`, f: Sys.memory / 100, c: Hw.pctColor(Sys.memory) },
            { k: "Cache", v: `${Hw.memCache.toFixed(1)} GB` },
        ];
        if (Hw.swapTotal > 0)
            r.push({ k: "Swap (zram)", v: `${Hw.swapUsed.toFixed(1)} / ${Hw.swapTotal.toFixed(0)} GB`, f: Hw.swapUsed / Hw.swapTotal });
        if (Hw.diskTotal > 0)
            r.push({ k: "Disk /", v: `${Hw.diskUsed} / ${Hw.diskTotal} GB`, f: Hw.diskUsed / Hw.diskTotal, c: Hw.pctColor(100 * Hw.diskUsed / Hw.diskTotal) });
        const temps = [];
        if (Hw.ramTemp) temps.push(`RAM ${Hw.ramTemp}°`);
        if (Hw.nvmeTemp) temps.push(`SSD ${Hw.nvmeTemp}°`);
        if (temps.length) r.push({ k: "Temps", v: temps.join("  ·  ") });
        if (Hw.topMem.length) {
            r.push({ h: "Biggest" });
            for (const [n, g] of Hw.topMem) r.push({ k: Hw.procName(n), v: `${g} GB` });
        }
        return r;
    }
}
