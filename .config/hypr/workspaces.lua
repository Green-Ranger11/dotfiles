-- Workspace Configuration
-- Workspace assignments and monitor bindings

-- Window-to-workspace assignments (silent = don't switch to workspace)
hl.window_rule({ name = "ws-kitty",   match = { class = "^(kitty)$" },                       workspace = "2 silent" })
hl.window_rule({ name = "ws-firefox", match = { class = "^(firefox)$" },                     workspace = "3 silent" })
hl.window_rule({ name = "ws-vesktop", match = { class = "^(vesktop|Vesktop|VencordDesktop)$" }, workspace = "1 silent" })
-- Steam: main window + login/friends windows all use class "steam".
-- While it bootstraps (first run, client updates) its window has an EMPTY
-- class and is only identifiable by title, hence the second rule.
hl.window_rule({ name = "ws-steam",   match = { class = "^(steam)$" },                       workspace = "4 silent" })
hl.window_rule({ name = "ws-steam-boot", match = { class = "^$", title = "^(Steam|Steam setup|Steam - Updating)$" }, workspace = "4 silent" })
-- Steam games (Proton and most native) use class steam_app_<appid>. Not
-- silent: launching a game should take you to it. Games whose class is the
-- exe name instead (BG3 below) need their own rule.
hl.window_rule({ name = "ws-steam-games", match = { class = "^(steam_app_[0-9]+)$" },        workspace = "4" })
-- Proton helper windows, gamescope-wrapped games and Steam's web helper
-- popups also belong with the games. steam_app_default = Proton games that
-- never set an appid class.
hl.window_rule({ name = "ws-steam-misc",  match = { class = "^(steam_app_default|steam_proton|steamwebhelper|gamescope)$" }, workspace = "4" })
-- Anything that declares itself a game via the content-type protocol.
hl.window_rule({ name = "ws-game-content", match = { content = "game" },                     workspace = "4" })
-- Scratchpad: a kitty running nvim on ~/Documents/scratch.md lives in the
-- "scratch" special workspace, toggled over everything with Super+S
-- (keybinds.lua). Not silent: the first launch should show it.
hl.window_rule({ name = "ws-scratch", match = { class = "^(nvim-scratch)$" },                workspace = "special:scratch" })
-- Baldur's Gate 3 (Steam 1086940, runs under Proton/XWayland).
-- Class is the exe name, NOT steam_app_<id>: bg3 = Vulkan, bg3_dx11 = DirectX11.
-- Not silent: launching the game should actually take you to it.
hl.window_rule({ name = "ws-bg3",     match = { class = "^(bg3|bg3_dx11)$" },                workspace = "4" })
-- Lock the cursor inside the game window while it's focused, so it can't slip
-- onto the ultrawide at screen edges. (In the old hyprlang config this rule
-- required the match:class form -- the class: form was rejected.)
hl.window_rule({ name = "bg3-confine", match = { class = "^(bg3|bg3_dx11)$" }, confine_pointer = 1 })

-- Monitor-workspace bindings
-- Workspaces 1/3/4 on the laptop panel.
-- Bound by description, not connector: these previously said eDP-2, which does
-- not exist (the panel is eDP-1), so all three bindings silently did nothing.
-- The panel differs per laptop, so pick it by hostname (default: the ROG).
local LAPTOP_PANELS = {
    battlestation = "BOE 0x0998", -- Lenovo Legion S7 15ACH6
    ["alesana-stealth"] = "BOE 0x09F9", -- MSI Stealth GS77 12UHS
}
local function hostname()
    local f = io.open("/etc/hostname")
    if not f then return "" end
    local h = f:read("*l") or ""
    f:close()
    return h
end
local LAPTOP_PANEL = "desc:" .. (LAPTOP_PANELS[hostname()] or "Thermotrex Corporation TL140VDXP10")

hl.workspace_rule({ workspace = "1", monitor = LAPTOP_PANEL, default = true })
-- ws3 follows the AOC at home (see EXTERNALS below); the panel otherwise.
-- Decided at config load so a reaped-then-recreated ws3 lands on the right
-- screen; place_external_workspace re-applies it on hotplug.
local function monitor_present(desc)
    local ok, mons = pcall(hl.get_monitors)
    if not ok or not mons then return false end
    for _, m in ipairs(mons) do
        if m.description:find(desc, 1, true) then return true end
    end
    return false
end
hl.workspace_rule({ workspace = "3", monitor = monitor_present("AOC 27G1G4") and "desc:AOC 27G1G4" or LAPTOP_PANEL })
hl.workspace_rule({ workspace = "4", monitor = LAPTOP_PANEL })

-- Workspace 2 on external monitor (Philips ultrawide)
-- Bind by description, not connector name: DP-2/DP-1 swap across replugs.
-- NOTE: a workspace can only be bound to ONE monitor; the LAST binding wins.
-- Binding to two monitors put ws2 on the disconnected one -> fell back to eDP-2.
hl.workspace_rule({ workspace = "2", monitor = "desc:Philips Consumer Electronics Company PHL 346B1C 1322131231233", default = true })

-- Keep workspace 2 on the external monitor, wherever we are.
-- A workspace rule binds to exactly ONE monitor, so the rule above only fires
-- at work (Philips). This puts ws2 on whatever non-laptop monitor is attached
-- -- Philips at work, AOC at home -- at startup and on every hotplug.
local LAPTOP_DESC = LAPTOP_PANEL:sub(#"desc:" + 1)

-- Known desks first, each with the workspaces it takes. Docks/adapters can
-- expose phantom sinks (e.g. a "Data Export Corporation EPDP" on the
-- Stealth's NVIDIA DP-5) that would otherwise win by being listed first.
local EXTERNALS = {
    { desc = "AOC 27G1G4", workspaces = { "2", "3" } },                                  -- home
    { desc = "Philips Consumer Electronics Company PHL 346B1C", workspaces = { "2" } }, -- work
}

local function place_external_workspace()
    local target, wss
    for _, e in ipairs(EXTERNALS) do
        for _, m in ipairs(hl.get_monitors()) do
            if m.description:find(e.desc, 1, true) then target, wss = m.name, e.workspaces break end
        end
        if target then break end
    end
    if not target then
        for _, m in ipairs(hl.get_monitors()) do
            if not m.description:find(LAPTOP_DESC, 1, true) then target, wss = m.name, { "2" } break end
        end
    end
    if not target then return end
    for _, ws in ipairs(wss) do
        -- Re-bind the rule too: the load-time ws3 rule can miss the AOC if it
        -- isn't detected yet at login, and a reaped workspace would then be
        -- recreated on the rule's (wrong) monitor.
        hl.workspace_rule({ workspace = ws, monitor = target })
        -- focus first: Hyprland reaps empty workspaces, so the workspace may
        -- not exist yet and move alone fails with "Workspace not found".
        hl.dispatch(hl.dsp.focus({ workspace = tonumber(ws) }))
        hl.dispatch(hl.dsp.workspace.move({ workspace = ws, monitor = target }))
    end
    hl.dispatch(hl.dsp.focus({ workspace = tonumber(wss[1]) }))
end

hl.on("hyprland.start", place_external_workspace)
hl.on("monitor.added", place_external_workspace)
-- Unplugged at home: send ws3's rule back to the panel.
hl.on("monitor.removed", function()
    if not monitor_present("AOC 27G1G4") then
        hl.workspace_rule({ workspace = "3", monitor = LAPTOP_PANEL })
    end
end)
