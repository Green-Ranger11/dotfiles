-- Per-laptop hardware, picked by hostname (mirrors quickshell/mocha/Machine.qml).
-- Default (no match) is the ROG, as before.

local function hostname()
    local ok, name = pcall(function()
        local f = io.open("/etc/hostname")
        if not f then return "" end
        local s = f:read("*l") or ""
        f:close()
        return s
    end)
    return ok and name or ""
end

local machines = {
    -- MSI Stealth GS77 12UHS: eDP on the Intel iGPU, RTX 3080 Ti for prime-run.
    -- No ASUS tooling; keyboard RGB is a USB SteelSeries KLC (no sysfs LED).
    ["alesana-stealth"] = {
        nvidiaSession = false,
        asus          = false,
        touchpad      = "elan0304:00-04f3:3208-touchpad",
    },
}

local rog = {
    nvidiaSession = true,
    asus          = true,
    touchpad      = "asuf1204:00-2808:0201-touchpad",
}

local host = hostname()
local m = machines[host] or rog
m.host = host
return m
