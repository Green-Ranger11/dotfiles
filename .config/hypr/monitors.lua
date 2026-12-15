-- Monitor Configuration
-- See https://wiki.hypr.land/Configuring/Basics/Monitors/

hl.monitor({
    output   = "",
    mode     = "preferred",
    position = "auto",
    scale    = 1,
})

-- Laptop panel scale, per machine (hypr/machine.lua). Quickshell's PowerAuto
-- re-applies this rule with the battery/AC refresh rate, using Machine.qml's
-- scale, so the two must agree.
local machine = require("machine")
if machine.panel then
    hl.monitor({
        output   = machine.panel.output,
        mode     = "preferred",
        position = "auto",
        scale    = machine.panel.scale,
    })
    -- Fractional scale: let XWayland apps (Steam, games) render at native
    -- resolution instead of being upscaled blurry. Games then run at the
    -- panel's real 2560x1440; Steam's own UI is scaled via env.lua.
    hl.config({ xwayland = { force_zero_scaling = true } })
end

-- Bind by description, not connector name: this panel enumerates as DP-1 or
-- DP-2 depending on the replug. The old `DP-2` rule matched nothing, so the
-- monitor fell through to the catch-all above and ran at 59.97Hz instead of
-- the 99.98Hz it supports.
hl.monitor({
    output   = "desc:Philips Consumer Electronics Company PHL 346B1C 1322131231233",
    mode     = "3440x1440@99.98",
    position = "auto",
    scale    = 1,
})

-- AOC reports 60Hz as its "preferred" mode but supports 144Hz. It also hangs
-- off the NVIDIA HDMI port (laptop eDP and the DP outputs are on the AMD iGPU).
hl.monitor({
    output   = "desc:AOC 27G1G4 0x0000421A",
    mode     = "1920x1080@144",
    position = "auto",
    scale    = 1,
})

-- Phantom sink: a USB-C dock/adapter on the Stealth's NVIDIA DP-5 reports a
-- 1920x1080@60 "Data Export Corporation EPDP" (serial 0x00000001) with no
-- screen behind it. Enabled, it sat between the panel and the AOC, swallowing
-- the cursor and windows and taking a workspace.
hl.monitor({
    output   = "desc:Data Export Corporation EPDP",
    disabled = true,
})
