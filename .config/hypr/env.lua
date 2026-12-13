-- Environment Variables
-- See https://wiki.hypr.land/Configuring/Advanced-and-Cool/Environment-variables/

-- PATH: include ~/.local/bin session-wide. Needed by anything Hyprland spawns
-- outside a zsh (which adds it itself) -- notably the herdr server, which
-- exec's `claude --resume <id>` during agent restore; without this it falls
-- back to plain shells and sessions silently don't resume.
hl.env("PATH", os.getenv("HOME") .. "/.local/bin:" .. (os.getenv("PATH") or "/usr/local/bin:/usr/bin"))

-- Cursor
hl.env("XCURSOR_SIZE", "24")

-- NVIDIA
-- Not on the Stealth: its eDP hangs off the Intel iGPU, and NVIDIA as the
-- session-wide GL/VA-API/GBM default keeps the RTX 3080 Ti awake (no runtime
-- suspend) and pushes every app's rendering across PCIe. Use prime-run there.
if require("machine").nvidiaSession then
    hl.env("LIBVA_DRIVER_NAME", "nvidia")
    hl.env("NVD_BACKEND", "direct")
    hl.env("__GLX_VENDOR_LIBRARY_NAME", "nvidia")
    hl.env("GBM_BACKEND", "nvidia-drm")
end
-- WLR_NO_HARDWARE_CURSORS removed: it is a wlroots variable, and Hyprland no
-- longer uses wlroots -- 0.55.4 ignores it entirely. Cursor behaviour is set
-- via the cursor block in appearance.lua.

-- Fractional panel scale (machine.lua) with xwayland force_zero_scaling:
-- Steam's UI is XWayland, so scale it itself instead of rendering tiny.
local panel = require("machine").panel
if panel and panel.scale ~= 1 then
    hl.env("STEAM_FORCE_DESKTOPUI_SCALING", tostring(panel.scale))
end

-- Wayland
hl.env("XDG_SESSION_TYPE", "wayland")

-- Qt
hl.env("QT_QPA_PLATFORM", "wayland;xcb")
hl.env("QT_QPA_PLATFORMTHEME", "kde")
hl.env("QT_WAYLAND_DISABLE_WINDOWDECORATION", "1")
hl.env("QT_AUTO_SCREEN_SCALE_FACTOR", "1")
hl.env("QT_STYLE_OVERRIDE", "kvantum")

-- LibreOffice: KDE/Qt backend instead of auto-detected gtk3. The gtk3 backend
-- calls gtk_window_maximize on every new document window (vcl/unx/gtk3/
-- gtkframe.cxx, SetDefaultSize), which covers the other tiled windows; the Qt
-- backends don't. kf6 also matches the Dolphin/KDE file dialogs.
hl.env("SAL_USE_VCLPLUGIN", "kf6")

-- Java
hl.env("_JAVA_AWT_WM_NONREPARENTING", "1")

-- XDG
hl.env("XDG_MENU_PREFIX", "arch-")

-- MangoHud FPS/mem overlay for all Vulkan apps (i.e. games). Session-wide so it
-- survives Steam re-exec'ing itself, which bypasses the .desktop wrapper. This
-- var is Vulkan-only, so GL desktop apps (kitty, firefox) are unaffected.
hl.env("MANGOHUD", "1")
