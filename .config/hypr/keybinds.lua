-- Keybindings Configuration
-- See https://wiki.hypr.land/Configuring/Basics/Binds/

local mainMod = "SUPER"
local machine = require("machine")

-- Yazi float (Super+Shift+E): 60% of the active monitor, never below the
-- old fixed 1600x900 (so the laptop panel is unchanged), never above 90%.
-- Computed in pixels at press time because two things break the obvious
-- "size = 60% 60%" rule on Hyprland 0.56.2: percent sizes are ignored
-- (window came up at kitty's own default 640x400), and kitty's
-- remember_window_size requests its last size (a tiled slot, often the
-- whole screen), which beats any size rule.
local function yaziFloat()
    local m = hl.get_active_monitor()
    local W, H = 1920, 1200
    if m then W, H = m.width / m.scale, m.height / m.scale end
    local w = math.floor(math.min(math.max(W * 0.6, 1600), W * 0.9))
    local h = math.floor(math.min(math.max(H * 0.6, 900), H * 0.9))
    hl.dispatch(hl.dsp.exec_cmd(
        "env YAZI_FLOAT=1 EDITOR=nvim kitty -o remember_window_size=no --class yazi-float yazi",
        { float = true, size = w .. " " .. h, center = true }))
end

-- Application launchers
hl.bind(mainMod .. " + RETURN", hl.dsp.exec_cmd("kitty"))
hl.bind(mainMod .. " + E",      hl.dsp.exec_cmd("thunar"))
-- Pickers live in the quickshell process; toggling them is an IPC call, not a
-- new process.
local QS = "qs -p $HOME/.config/quickshell/mocha ipc call "
hl.bind(mainMod .. " + D",      hl.dsp.exec_cmd(QS .. "launcher toggle"))
hl.bind(mainMod .. " + period", hl.dsp.exec_cmd(QS .. "emoji toggle"))
hl.bind(mainMod .. " + slash",  hl.dsp.exec_cmd(QS .. "bitwarden toggle"))
hl.bind(mainMod .. " + SHIFT + V", hl.dsp.exec_cmd(QS .. "clipboard toggle"))
hl.bind(mainMod .. " + SHIFT + B", hl.dsp.exec_cmd(QS .. "bluetooth toggle"))
hl.bind(mainMod .. " + SHIFT + N", hl.dsp.exec_cmd(QS .. "network toggle"))
hl.bind(mainMod .. " + Escape", hl.dsp.exec_cmd(QS .. "power toggle"))
-- herdr agent cockpit. herdr-bin (AUR) puts it in /usr/bin; older curl
-- installs in ~/.local/bin are on PATH too (env.lua).
hl.bind(mainMod .. " + SHIFT + RETURN", hl.dsp.exec_cmd("kitty --class herdr -e herdr"))

-- Window management
hl.bind(mainMod .. " + Q", hl.dsp.window.close())
hl.bind(mainMod .. " + V", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mainMod .. " + P", hl.dsp.window.pseudo()) -- dwindle
hl.bind(mainMod .. " + C", hl.dsp.exec_cmd("hyprpicker -a -f hex"))

-- Session
hl.bind(mainMod .. " + M", hl.dsp.exit())
hl.bind(mainMod .. " + B", hl.dsp.exec_cmd("qs ipc -p " .. os.getenv("HOME") .. "/.config/quickshell/mocha call lock trigger"))
hl.bind(mainMod .. " + SHIFT + E", yaziFloat)

-- Scratchpad (Super+S): kitty + nvim on ~/Documents/scratch.md, parked in
-- the "scratch" special workspace by the rule in workspaces.lua. One key:
--   not running        -> launch (lands in the special, shown on this monitor)
--   focused            -> hide
--   open but elsewhere -> go to it (other monitor / forgot it's open)
--   hidden             -> show on this monitor
local scratchLaunchedAt = 0
local function scratch()
    local w = hl.get_window("class:nvim-scratch")
    if not w then
        -- kitty+nvim take ~0.5s to map; a second press in that gap would
        -- launch a second scratchpad (and nvim's swap-file prompt).
        if os.time() - scratchLaunchedAt < 2 then return end
        scratchLaunchedAt = os.time()
        hl.dispatch(hl.dsp.exec_cmd("kitty --class nvim-scratch -o remember_window_size=no nvim " .. os.getenv("HOME") .. "/Documents/scratch.md"))
        return
    end
    local a = hl.get_active_window()
    if w.workspace.visible and not (a and a.class == "nvim-scratch") then
        hl.dispatch(hl.dsp.focus({ window = w }))
    else
        hl.dispatch(hl.dsp.workspace.toggle_special("scratch"))
    end
end
hl.bind(mainMod .. " + S", scratch)

-- Hardware controls
hl.bind(mainMod .. " + SHIFT + P", hl.dsp.exec_cmd("brightnessctl s +5%"))
hl.bind(mainMod .. " + SHIFT + O", hl.dsp.exec_cmd("brightnessctl s 5%-"))

-- Fn keys
hl.bind("XF86AudioMute",          hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), { locked = true })
-- ASUS keyboard backlight / Aura. The MSI Stealth's SteelSeries keyboard
-- handles its own Fn brightness keys in firmware, so nothing to bind there.
if machine.asus then
    hl.bind(mainMod .. " + SHIFT + K", hl.dsp.exec_cmd("asusctl aura effect --next-mode"))
    hl.bind("XF86KbdBrightnessDown",  hl.dsp.exec_cmd("brightnessctl -d asus::kbd_backlight s 1-"),  { locked = true })
    hl.bind("XF86KbdBrightnessUp",    hl.dsp.exec_cmd("brightnessctl -d asus::kbd_backlight s +1"),  { locked = true })
    hl.bind("XF86Launch3",            hl.dsp.exec_cmd("asusctl aura effect --next-mode"),            { locked = true })
end
hl.bind("XF86MonBrightnessDown",  hl.dsp.exec_cmd("brightnessctl s 5%-"), { repeating = true })
hl.bind("XF86MonBrightnessUp",    hl.dsp.exec_cmd("brightnessctl s +5%"), { repeating = true })

-- Touchpad toggle, natively in Lua (was a /tmp/touchpad-off shell one-liner).
-- State lives in this upvalue, so a config reload resets it to "enabled"
-- (the old /tmp marker reset on reboot anyway).
local touchpadEnabled = true
local function toggleTouchpad()
    touchpadEnabled = not touchpadEnabled
    hl.device({ name = machine.touchpad, enabled = touchpadEnabled })
    hl.exec_cmd('notify-send -a "Touchpad" -t 2000 "Touchpad" "' .. (touchpadEnabled and "Enabled" or "Disabled") .. '"')
end
hl.bind("XF86TouchpadToggle", toggleTouchpad, { locked = true })
hl.bind("F10", toggleTouchpad)

hl.bind("XF86Sleep",  hl.dsp.exec_cmd("systemctl suspend"),  { locked = true })
hl.bind("XF86RFKill", hl.dsp.exec_cmd("rfkill toggle all"),  { locked = true })

-- M keys
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),   { repeating = true })
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%+"),   { repeating = true })
hl.bind("XF86AudioMicMute",     hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"), { locked = true })
if machine.asus then
    hl.bind("XF86Launch1",      hl.dsp.exec_cmd("rog-control-center"),                           { locked = true })
end

-- Screenshots (each command shared by its PRINT-key and letter-key binds)
local shotFull = [[grim -o "$(hyprctl -j monitors | jq -r '.[] | select(.focused) | .name')" ~/Pictures/Screenshots/$(date +%Y-%m-%d_%H-%M-%S).png && notify-send -a "Screenshot" "Screenshot saved" "Saved to Pictures/Screenshots"]]
local shotEdit = [[grim -g "$(slurp)" - | swappy -f - && notify-send -a "Screenshot" "Screenshot saved" "Saved to Pictures"]]
-- Esc in slurp must stop here: piping an empty grim would wipe the clipboard.
local shotClip = [[area=$(slurp -d) && grim -g "$area" - | wl-copy -t image/png && notify-send -a "Screenshot" -t 2000 "Screenshot copied" "Paste it anywhere"]]

-- Full screen (focused monitor) straight to file
hl.bind("PRINT",              hl.dsp.exec_cmd(shotFull))
hl.bind(mainMod .. " + I",    hl.dsp.exec_cmd(shotFull))
-- Region to editor, then save
hl.bind("CONTROL + PRINT",    hl.dsp.exec_cmd(shotEdit))
hl.bind("CONTROL + I",        hl.dsp.exec_cmd(shotEdit))
-- Region to clipboard
hl.bind("SHIFT + CONTROL + PRINT", hl.dsp.exec_cmd(shotClip))
hl.bind("SHIFT + CONTROL + I",     hl.dsp.exec_cmd(shotClip))
hl.bind(mainMod .. " + SHIFT + S", hl.dsp.exec_cmd(shotClip)) -- same as Windows

-- Move focus with mainMod + vim keys / arrow keys
local focusDirs = { h = "left", l = "right", k = "up", j = "down",
                    left = "left", right = "right", up = "up", down = "down" }
for key, dir in pairs(focusDirs) do
    hl.bind(mainMod .. " + " .. key, hl.dsp.focus({ direction = dir }))
end

-- Switch workspaces with mainMod + [0-9]
-- Move active window to a workspace with mainMod + SHIFT + [0-9]
for i = 1, 10 do
    local key = i % 10 -- 10 maps to key 0
    hl.bind(mainMod .. " + " .. key,           hl.dsp.focus({ workspace = i }))
    hl.bind(mainMod .. " + SHIFT + " .. key,   hl.dsp.window.move({ workspace = i }))
end

-- Scroll through workspaces with mainMod + scroll
hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + mouse_up",   hl.dsp.focus({ workspace = "e-1" }))

-- Move/resize windows with mainMod + LMB/RMB and dragging
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(),   { mouse = true })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Move workspaces to different monitors
hl.bind("CTRL + ALT + " .. mainMod .. " + SHIFT + period", hl.dsp.workspace.move({ monitor = "r" }))
hl.bind("CTRL + ALT + " .. mainMod .. " + SHIFT + comma",  hl.dsp.workspace.move({ monitor = "l" }))
