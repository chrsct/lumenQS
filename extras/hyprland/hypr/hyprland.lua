hl.monitor({
    output = "",
    mode = "1920x1080@60",
    position = "0x0",
    scale = "1",
})

local terminal = "kitty --start-as=minimized"
local google_lens = "quicksnip"
local fileManager = "nautilus"

hl.env("XCURSOR_SIZE", "24")
hl.env("XDG_CURRENT_DESKTOP", "Hyprland")
hl.env("XDG_SESSION_TYPE", "wayland")
hl.env("HYPRCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_THEME", "BibataIce")
hl.env("XCURSOR_THEME", "BibataIce")
hl.env("XCURSOR_SIZE", "19")

hl.permission({ binary = "/usr/(bin|local/bin)/grim", type = "screencopy", mode = "allow" })
hl.permission({ binary = "/usr/(lib|libexec|lib64)/xdg-desktop-portal-hyprland", type = "screencopy", mode = "allow" })
hl.permission({ binary = "/usr/(bin|local/bin)/hyprpm", type = "plugin", mode = "allow" })

hl.curve("fluent", { type = "bezier", points = { { 0.05, 0.9 }, { 0.1, 1.0 } } })
hl.curve("easeOutExpo", { type = "bezier", points = { { 0.16, 1.0 }, { 0.3, 1.0 } } })
hl.curve("easeInOut", { type = "bezier", points = { { 0.4, 0.0 }, { 0.2, 1.0 } } })

hl.animation({ leaf = "windows", enabled = true, speed = 4, bezier = "fluent", style = "popin 85%" })
hl.animation({ leaf = "windowsIn", enabled = true, speed = 4, bezier = "fluent", style = "popin 85%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 3, bezier = "easeInOut", style = "popin 85%" })
hl.animation({ leaf = "windowsMove", enabled = true, speed = 4, bezier = "fluent" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 4, bezier = "fluent", style = "slide" })
hl.animation({ leaf = "fade", enabled = true, speed = 3, bezier = "easeOutExpo" })
hl.animation({ leaf = "layers", enabled = true, speed = 3, bezier = "easeOutExpo", style = "fade" })
hl.animation({ leaf = "border", enabled = true, speed = 5, bezier = "easeOutExpo" })

hl.window_rule({
    match = {
        class = ".*",
    },
    immediate = true,
})

hl.window_rule({
    match = {
        float = true,
    },
    rounding = 10,
    rounding_power = 10,
})

hl.window_rule({
    match = {
        class = "^(exodus)$",
    },
    float = true,
    stay_focused = true,
    pin = true,
})

hl.window_rule({
    name = "keep_float_size",
    match = {
        float = true,
    },
    persistent_size = true,
})

hl.layer_rule({
    match = { namespace = "match:namespace waybar" },
    ignore_alpha = 0,
})

hl.device({
    name = "epic-mouse-v1",
    sensitivity = -0.5,
    disable_while_typing = false
})

local mainMod = "SUPER"

hl.bind("SUPER + Super_L", hl.dsp.exec_cmd("qs -c lumenqs ipc call lumenqs toggleLauncher"), { release = true })
hl.bind(mainMod .. " + Q", hl.dsp.exec_cmd(terminal))
hl.bind(mainMod .. " + C", hl.dsp.window.close())
hl.bind(mainMod .. " + M", hl.dsp.exec_cmd("qs -c lumenqs ipc call lumenqs toggleMenu"))
hl.bind(mainMod .. " + SHIFT + M", hl.dsp.exec_cmd("qs -c lumenqs ipc call lumenqs togglePower"))
hl.bind(mainMod .. " + comma", hl.dsp.exec_cmd("qs -c lumenqs ipc call lumenqs toggleSettings"))
hl.bind(mainMod .. " + E", hl.dsp.exec_cmd(fileManager))
hl.bind(mainMod .. " + V", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mainMod .. " + P", hl.dsp.window.pseudo())
hl.bind(mainMod .. " + J", hl.dsp.layout("togglesplit"))
hl.bind(mainMod .. " + I", hl.dsp.exec_cmd("killall -SIGUSR1 waybar"))
hl.bind(mainMod .. " + L", hl.dsp.exec_cmd("qs -c lumenqs ipc call lumenqs toggleWallpaper"))
hl.bind(mainMod .. " + ALT + R", hl.dsp.exec_cmd("~/.config/hypr/screenrecord/toggle-record.sh"))
hl.bind(mainMod .. " + left", hl.dsp.focus({ direction = "left" }))
hl.bind(mainMod .. " + right", hl.dsp.focus({ direction = "right" }))
hl.bind(mainMod .. " + up", hl.dsp.focus({ direction = "up" }))
hl.bind(mainMod .. " + down", hl.dsp.focus({ direction = "down" }))
hl.bind(mainMod .. " + 1", hl.dsp.focus({ workspace = 1 }))
hl.bind(mainMod .. " + 2", hl.dsp.focus({ workspace = 2 }))
hl.bind(mainMod .. " + 3", hl.dsp.focus({ workspace = 3 }))
hl.bind(mainMod .. " + 4", hl.dsp.focus({ workspace = 4 }))
hl.bind(mainMod .. " + 5", hl.dsp.focus({ workspace = 5 }))
hl.bind(mainMod .. " + 6", hl.dsp.focus({ workspace = 6 }))
hl.bind(mainMod .. " + 7", hl.dsp.focus({ workspace = 7 }))
hl.bind(mainMod .. " + 8", hl.dsp.focus({ workspace = 8 }))
hl.bind(mainMod .. " + 9", hl.dsp.focus({ workspace = 9 }))
hl.bind(mainMod .. " + 0", hl.dsp.focus({ workspace = 10 }))
hl.bind(mainMod .. " + SHIFT + 1", hl.dsp.window.move({ workspace = 1 }))
hl.bind(mainMod .. " + SHIFT + 2", hl.dsp.window.move({ workspace = 2 }))
hl.bind(mainMod .. " + SHIFT + 3", hl.dsp.window.move({ workspace = 3 }))
hl.bind(mainMod .. " + SHIFT + 4", hl.dsp.window.move({ workspace = 4 }))
hl.bind(mainMod .. " + SHIFT + 5", hl.dsp.window.move({ workspace = 5 }))
hl.bind(mainMod .. " + SHIFT + 6", hl.dsp.window.move({ workspace = 6 }))
hl.bind(mainMod .. " + SHIFT + 7", hl.dsp.window.move({ workspace = 7 }))
hl.bind(mainMod .. " + SHIFT + 8", hl.dsp.window.move({ workspace = 8 }))
hl.bind(mainMod .. " + SHIFT + 9", hl.dsp.window.move({ workspace = 9 }))
hl.bind(mainMod .. " + SHIFT + 0", hl.dsp.window.move({ workspace = 10 }))
hl.bind(mainMod .. " + S", hl.dsp.workspace.toggle_special("magic"))
hl.bind(mainMod .. " + SHIFT + S", hl.dsp.window.move({ workspace = "special:magic" }))
hl.bind(mainMod .. " + PRINT", hl.dsp.exec_cmd("~/.config/hypr/screenshot/screenshot.sh"))
hl.bind(mainMod .. " + Scroll_Lock", hl.dsp.exec_cmd("lens-shot"))
hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + mouse_up", hl.dsp.focus({ workspace = "e-1" }))
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag())
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize())

hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+ && qs -c lumenqs ipc call lumenqs showVolume"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%- && qs -c lumenqs ipc call lumenqs showVolume"), { locked = true, repeating = true })
hl.bind("XF86AudioMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle && qs -c lumenqs ipc call lumenqs showVolume"), { locked = true, repeating = true })
hl.bind("XF86AudioMicMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"), { locked = true, repeating = true })
hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%+ && qs -c lumenqs ipc call lumenqs showBrightness"), { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%- && qs -c lumenqs ipc call lumenqs showBrightness"), { locked = true, repeating = true })

hl.bind("XF86AudioNext", hl.dsp.exec_cmd("playerctl next"), { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("playerctl previous"), { locked = true })
hl.bind("switch:on:Lid Switch", hl.dsp.exec_cmd("qs -c lumenqs ipc call lumenqs lock"), { locked = true })

hl.config({
    general = {
        gaps_in = 8,
        gaps_out = { top = 12, right = 16, bottom = 16, left = 16 },
        border_size = 0,
        col = {
            active_border = { colors = { "rgb(DCDCDC)", "rgb(DCDCDC)" }, angle = 45 },
            inactive_border = "rgb(8D8D8D)",
        },
        resize_on_border = false,
        allow_tearing = true,
        layout = "dwindle",
    },
    decoration = {
        rounding = 16,
        rounding_power = 10,
        active_opacity = 1.0,
        inactive_opacity = 0.8,
        shadow = {
            enabled = true,
            range = 4,
            render_power = 3,
            color = "rgba(1a1a1aee)",
        },
        blur = {
            enabled = true,
            size = 8,
            passes = 3,
            new_optimizations = true,
            vibrancy = 0.2,
        },
        motion_blur = {
            enabled = true,
            samples = 3
        },
        dim_special = 0,
    },
    dwindle = {
        preserve_split = true,
    },
    master = {
        new_status = "master",
    },
    misc = {
        force_default_wallpaper = 0,
        disable_hyprland_logo = true,
        font_family = "JetBrainsMono Nerd Font",
        vrr = 1,
        animate_manual_resizes = false,
        animate_mouse_windowdragging = false,
        enable_swallow = true,
    },
    input = {
        kb_layout = "us",
        kb_variant = "",
        kb_model = "",
        kb_options = "",
        kb_rules = "",
        follow_mouse = 1,
        sensitivity = 0,
        touchpad = {
            natural_scroll = false,
        },
    },
})

hl.on("hyprland.start", function()
    hl.exec_cmd("kitty -1 --start-as=hidden")
    hl.exec_cmd("quickshell -c lumenqs &")
    hl.exec_cmd("awww-daemon &")    
    hl.exec_cmd("dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP &")
    hl.exec_cmd("gsettings set org.gnome.desktop.interface font-name 'JetBrainsMono Nerd Font 11'")
    hl.exec_cmd("~/.config/hypr/battery.sh &")
end)

hl.layer_rule({
    name = "lumenqs-lock-blur",
    match = { namespace = "^lumenqs-(lock|special|power)$" },
    blur = true,
    ignore_alpha = 0.0,
})

hl.layer_rule({
    name = "lumenqs-no-blur",
    match = { namespace = "^lumenqs-(?!lock|special|power).*" },
    blur = false,
})