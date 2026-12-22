-- Window Rules Configuration
-- See https://wiki.hypr.land/Configuring/Basics/Window-Rules/

-- Path of Exile - Awakened PoE Trade overlay
hl.window_rule({ name = "apt-tag",     match = { title = "Awakened PoE Trade" }, tag = "+apt" })
hl.window_rule({ name = "apt-style", match = { tag = "apt" },
    float       = true,
    no_blur     = true,
    no_focus    = true,
    no_shadow   = true,
    border_size = 0,
    size        = "100% 100%",
    center      = true,
})

-- Path of Exile - main game
hl.window_rule({ name = "poe-tag-title", match = { title = "Path of Exile" },     tag = "+poe" })
hl.window_rule({ name = "poe-tag-class", match = { class = "steam_app_238960" },  tag = "+poe" })
hl.window_rule({ name = "poe-float",     match = { tag = "poe" },                 float = true })

-- Path of Exile 2 - always tiled. Separate tag so the PoE1 float rule above
-- never catches it (title "Path of Exile 2", Proton class steam_app_2694490).
hl.window_rule({ name = "poe2-tag-title", match = { title = "^(Path of Exile 2)$" },   tag = "+poe2" })
hl.window_rule({ name = "poe2-tag-class", match = { class = "^(steam_app_2694490)$" }, tag = "+poe2" })
hl.window_rule({ name = "poe2-tile",      match = { tag = "poe2" },                    tile = true })

-- Wakfu
hl.window_rule({ name = "wak-tag",  match = { title = "WAKFU" }, tag = "+wak" })
hl.window_rule({ name = "wak-tile", match = { tag = "wak" },     tile = true, workspace = "5" })

-- Firefox Picture-in-Picture
hl.window_rule({ name = "ff-pip", match = { class = "^(firefox)$", title = "^(Picture-in-Picture)$" },
    keep_aspect_ratio = true,
    border_size       = 0,
    pin               = true,
    float             = true,
})
hl.window_rule({ name = "ff-main-pin", match = { class = "^(firefox)$", title = "^(Firefox)$" },
    pin   = true,
    float = true,
})

-- Dofus
hl.window_rule({ name = "dofus-tag",  match = { title = "Dofus" }, tag = "+dofus" })
hl.window_rule({ name = "dofus-tile", match = { tag = "dofus" },   tile = true })

-- Yazi floating file manager. Size and centering come from the exec rules in
-- keybinds.lua (yaziFloat): a percent `size` here is ignored on 0.56.2, and a
-- pixel one can't fit both monitors.
hl.window_rule({ name = "yazi-float", match = { class = "^(yazi-float)$" }, float = true })

-- Remmina: session windows fill the workspace, main window stays behind.
-- Both windows share class org.remmina.Remmina; only the session window has
-- initial_title "Remmina" (its title becomes the profile name), while the
-- main window's is "Remmina Remote Desktop Client". maximize (not fullscreen)
-- keeps waybar visible and draws above the floating main window, which is
-- there again when the session closes.
hl.window_rule({
    name  = "remmina-session-maximize",
    match = { class = "^(org\\.remmina\\.Remmina)$", initial_title = "^(Remmina)$" },
    maximize = true,
})

-- qBittorrent: match kitty's background_opacity 0.85
hl.window_rule({ name = "qbit-opacity", match = { class = "^(org\\.qbittorrent\\.qBittorrent)$" }, opacity = "0.85" })

-- Quickshell bar: blur what's behind its 85% background, like kitty's.
hl.layer_rule({ name = "qs-bar-blur", match = { namespace = "^(quickshell-bar)$" }, blur = true })

-- Android Emulator (XWayland): float at its own size. Tiled, the phone screen
-- gets squeezed into a column and its toolbar (a separate window the emulator
-- keeps beside the main one) lands off-screen. Covers Extended Controls too.
-- Opens on workspace 2 (next to the terminal); still free to move after.
hl.window_rule({ name = "android-emu-float", match = { class = "^(Emulator)$" }, float = true, workspace = "2" })
