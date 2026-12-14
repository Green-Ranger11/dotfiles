import QtQuick
import ".."

// EC performance mode (msi-ec) + fan speed. Icon = mode (leaf eco, scale
// comfort, rocket turbo); a snowflake joins the value while Cooler Boost runs.
// Click pins the card, which has the mode / Cooler Boost switches.
Stat {
    visible: Hw.fans.length > 0
    icon: Hw.modeIcon[Hw.ecShift] ?? Hw.modeIcon.fan
    iconColor: Hw.ecShift === "turbo" ? Theme.peach : Hw.ecShift === "eco" ? Theme.iconMid : Theme.iconOn
    value: (Hw.fanMax / 1000).toFixed(1) + "k" + (Hw.coolerBoost ? " " + Hw.modeIcon.boost : "")
    valueColor: Hw.coolerBoost ? Theme.sky : Theme.mainFg

    detailsTitle: "Cooling & power"
    details: {
        const r = [];
        if (Hw.ecShift) r.push(
            { k: "EC mode", buttons: ["eco", "comfort", "turbo"].map(m => ({
                icon: Hw.modeIcon[m], label: Hw.cap(m), on: Hw.ecShift === m, act: () => Hw.ecWrite("shift_mode", m) })) },
            { k: "Fans", buttons: [
                { icon: Hw.modeIcon.fan, label: "Auto", on: !Hw.coolerBoost, act: () => Hw.ecWrite("cooler_boost", "off") },
                { icon: Hw.modeIcon.boost, label: "Max", on: Hw.coolerBoost, act: () => Hw.ecWrite("cooler_boost", "on") },
            ] },
            { k: "Fan curve", v: Hw.ecFanMode });
        if (Hw.gameProfile) r.push(
            { h: Hw.gameActive ? "Gaming (game running)" : "Gaming (applied at game launch)" },
            { k: "Profile", buttons: [
                { icon: Hw.modeIcon.quiet, label: "Quiet", on: Hw.gameProfile === "quiet", act: () => Hw.setGameProfile("quiet") },
                { icon: Hw.modeIcon.turbo, label: "Balanced", on: Hw.gameProfile === "balanced", act: () => Hw.setGameProfile("balanced") },
                { icon: Hw.modeIcon.max, label: "Max", on: Hw.gameProfile === "max", act: () => Hw.setGameProfile("max") },
            ] },
            { k: "", v: ({ quiet: "comfort, auto fans · GPU throttles past 75°",
                           balanced: "turbo, auto fans",
                           max: "turbo + fans 100%" })[Hw.gameProfile] });
        const names = ["CPU fan", "GPU fan"];
        const duty = [Hw.ecCpu[1], Hw.ecGpu[1]];
        Hw.fans.forEach((rpm, i) => r.push({
            k: names[i] ?? `Fan ${i + 1}`,
            v: `${rpm} rpm` + (duty[i] > 0 ? `  ·  ${duty[i]}%` : ""),
            f: duty[i] > 0 ? duty[i] / 100 : undefined }));
        if (Hw.ecCpu.length) r.push({ k: "EC temps", v: `CPU ${Hw.ecCpu[0]}°  ·  GPU ${Hw.ecGpu[0]}°` });
        r.push({ h: "System" }, { k: "Uptime", v: Hw.uptime }, { k: "Kernel", v: Hw.kernel });
        return r;
    }
}
