-- Compositor config for the Buba OS session. Written for Hyprland 0.55+ (Lua), tested on 0.57.2.
-- Started by `buba session`; your own ~/.config/hypr is never read or changed.
-- Personal additions go in ~/.config/buba/user.lua, which is loaded last.

local home = os.getenv("HOME")
local runtime = os.getenv("XDG_RUNTIME_DIR") or "/tmp"
local config_dir = (os.getenv("XDG_CONFIG_HOME") or home .. "/.config") .. "/buba"
local state_dir = (os.getenv("XDG_STATE_HOME") or home .. "/.local/state") .. "/buba"

local function read(path)
    local f = io.open(path, "r")
    if not f then return "" end
    local s = f:read("a")
    f:close()
    return s
end
local function setting(json, key, default)
    local text = json:match('"' .. key .. '"%s*:%s*"([^"]*)"')
    if text and text ~= "" then return text end
    local flag = json:match('"' .. key .. '"%s*:%s*(%a+)')
    if flag == "true" or flag == "false" then return flag == "true" end
    return tonumber(json:match('"' .. key .. '"%s*:%s*([%d.]+)')) or default
end

local config = read(config_dir .. "/config.json")
local state = read(state_dir .. "/state.json")
local safe = read(runtime .. "/buba-safe") ~= ""
local plain = safe or os.getenv("BUBA_PLAIN") == "1"      -- no graphics driver: the processor draws everything
local blur = plain and "off" or setting(state, "blur", "full")
local motion = plain and "reduced" or setting(state, "motion", "full")
local saving = setting(state, "saving", false)      -- on battery: one pass of blur and no shadows
if saving and blur == "full" then blur = "light" end

local dark = setting(state, "dark", true)
local free = setting(state, "layout", "tile") == "float"
local buttons_left = setting(state, "buttonsLeft", false)
local hue = setting(state, "hue", 0.72)       -- of the wallpaper, worked out by the shell

local terminal = setting(config, "terminal", "foot")
local files = setting(config, "files", "buba files")
local browser = setting(config, "browser", "buba browser")

------------------------------------------------------------------ screen, input
local scale = setting(config, "scale", "auto")
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = scale })

-- Hyprland's "auto" gives 1.5 above 140 dots per inch, so a 15.6" 1920x1080 laptop would only have room for
-- 1280x720. For the built-in panel we pick 2, 1.6 or 1.25 from its EDID (the data sheet a panel carries),
-- and only if 1400 points of width stay. 1920x1080 at 15.6" becomes 1.25, the same as on Windows.
local function panel_scale(edid)
    if #edid < 128 then return nil end
    local function b(i) return edid:byte(i + 1) end
    local w, h = b(56) + (b(58) >> 4) * 256, b(59) + (b(61) >> 4) * 256
    local mm = b(66) + (b(68) >> 4) * 256
    if mm == 0 then mm = b(21) * 10 end
    if w == 0 or mm == 0 then return nil end
    for _, s in ipairs({ { 2, 1, 230 }, { 8, 5, 180 }, { 5, 4, 130 } }) do
        local up, down, ppi = s[1], s[2], s[3]
        if w / mm * 25.4 >= ppi and w * down / up >= 1400 and w * down % up == 0 and h * down % up == 0 then return up / down end
    end
    return 1
end
if scale == "auto" then
    for card = 0, 4 do
        for _, name in ipairs({ "eDP-1", "eDP-2", "LVDS-1", "DSI-1" }) do
            local s = panel_scale(read("/sys/class/drm/card" .. card .. "-" .. name .. "/edid"))
            if s then hl.monitor({ output = name, mode = "preferred", position = "auto", scale = s }) end
        end
    end
end

-- "us,in:tam" means English (US), and the Indian layout in its Tamil variant.
local layouts, variants = {}, {}
for entry in tostring(setting(config, "keyboard", "us")):gmatch("[^,]+") do
    local layout, variant = entry:match("^([%w_]+):?([%w_-]*)$")
    if layout then layouts[#layouts + 1] = layout; variants[#variants + 1] = variant end
end

hl.config({
    input = {
        kb_layout = #layouts > 0 and table.concat(layouts, ",") or "us",
        kb_variant = table.concat(variants, ","),
        kb_options = #layouts > 1 and "grp:alt_shift_toggle" or "",
        follow_mouse = 1,
        touchpad = {
            natural_scroll = setting(config, "naturalScroll", true),
            tap_to_click = setting(config, "tapToClick", true),
            disable_while_typing = true,
        },
    },
})
hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })

------------------------------------------------------------------ look
hl.config({
    general = {
        gaps_in = 4, gaps_out = 8, border_size = 1,
        col = { active_border = "rgba(ffffff38)", inactive_border = "rgba(ffffff14)" },
        resize_on_border = true,
        layout = "dwindle",
    },
    decoration = {
        rounding = 14,
        shadow = { enabled = not plain and not saving, range = 24, render_power = 3, color = "rgba(00000055)" },
        blur = {
            enabled = blur ~= "off",
            size = blur == "light" and 6 or 8,
            passes = blur == "light" and 1 or 3,
            vibrancy = 0.35,       -- colour boost after the blur
            noise = 0.01,
            popups = true,
            popups_ignorealpha = 0.5,
        },
    },
    animations = { enabled = motion ~= "reduced" },
    dwindle = { preserve_split = true },
    misc = {
        disable_hyprland_logo = true, disable_splash_rendering = true, force_default_wallpaper = 0,
        background_color = "rgba(0c0a14ff)",
        allow_session_lock_restore = true,   -- a crashed lock screen can be started again
        key_press_enables_dpms = true, mouse_move_enables_dpms = true,
    },
    ecosystem = { no_update_news = true, no_donation_nag = true },
})

-- Same springs as the shell, see shell/theme/Spring.js. Calm mode removes the overshoot.
local calm = motion ~= "full"
hl.curve("panel", { type = "spring", mass = 1, stiffness = 225, damping = calm and 30 or 23.4 })
hl.curve("retreat", { type = "spring", mass = 1, stiffness = 361, damping = 38 })
hl.curve("follow", { type = "spring", mass = 1, stiffness = 484, damping = calm and 44 or 36.1 })
hl.curve("soft", { type = "bezier", points = { { 0.2, 0 }, { 0, 1 } } })
hl.animation({ leaf = "windows", enabled = true, speed = 4, spring = "follow" })
hl.animation({ leaf = "windowsIn", enabled = true, speed = 4, spring = "panel", style = "popin 90%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 3, spring = "retreat", style = "popin 92%" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 4, spring = "follow", style = "slide" })
hl.animation({ leaf = "fade", enabled = true, speed = 1.5, bezier = "soft" })
hl.animation({ leaf = "layers", enabled = false })   -- the shell animates itself

-- Glass: blur only where a buba surface is at least half opaque, so soft shadows are left alone.
hl.layer_rule({ name = "buba-glass", match = { namespace = "^buba-bar$" }, blur = true, ignore_alpha = 0.5 })

------------------------------------------------------------------ windows
hl.window_rule({ name = "xwayland-drags", match = { class = "^$", title = "^$", xwayland = true, float = true, fullscreen = false, pin = false }, no_focus = true })
if free then hl.window_rule({ name = "free-windows", match = { class = ".*" }, float = true }) end
hl.window_rule({ name = "small-dialogs", match = { title = "^(Open File|Save File|Save As|Open Folder|File Upload).*" }, float = true })
hl.window_rule({ name = "small-tools", match = { class = "^(org.gnome.Calculator|pavucontrol|nm-connection-editor|org.pulseaudio.pavucontrol)$" }, float = true })
hl.window_rule({ name = "settings", match = { class = "^buba.(settings|installer)$" }, float = true, center = true })

-- Hyprland cannot minimise. A minimised window waits on a hidden workspace, and the bar shows its icon faded.
-- It also ignores the minimise button that programs draw themselves. So every window gets our title bar, `buba sync`
-- hides the buttons of GTK programs, and our own apps call the functions below. They are global for `hyprctl eval`.
local hidden = "special:minimized"
buba = {}
function buba.minimize(w)
    w = w or hl.get_active_window()
    if w then hl.dispatch(hl.dsp.window.move({ workspace = hidden, follow = false, window = "address:" .. w.address })) end
end
-- A window that is alone in the side by side style fills the screen already, so maximising it would change nothing. It
-- becomes a smaller free window instead, as when Windows restores one. The next click then maximises it.
function buba.maximize()
    local w = hl.get_active_window()
    if not w then return end
    local alone = not w.floating
    for _, other in ipairs(alone and hl.get_windows() or {}) do
        if other.address ~= w.address and not other.floating and other.workspace and other.workspace.id == w.workspace.id then alone = false end
    end
    local toggle = hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" })
    if not alone then hl.dispatch(toggle) return end
    if w.fullscreen == 1 then hl.dispatch(toggle) end      -- left over from when it had neighbours
    local screen = hl.get_active_monitor()
    hl.dispatch(hl.dsp.window.float({ action = "on" }))
    hl.dispatch(hl.dsp.window.resize({ x = math.floor(screen.width / screen.scale * 0.7), y = math.floor(screen.height / screen.scale * 0.68), relative = false }))
    hl.dispatch(hl.dsp.window.center())
end
function buba.bring(address)   -- to this workspace if it was minimised, and in front of the others
    local at = "address:" .. address
    local w = hl.get_window(at)
    if not w then return end
    if w.workspace and w.workspace.name == hidden then
        hl.dispatch(hl.dsp.window.move({ workspace = hl.get_active_workspace().id, follow = false, window = at }))
    end
    hl.dispatch(hl.dsp.focus({ window = at }))
    if w.floating then hl.dispatch(hl.dsp.window.alter_zorder({ mode = "top", window = at })) end
end
hl.on("window.minimize", function(w, on) if on then buba.minimize(w) else buba.bring(w.address) end end)

-- hsl to "rgba(rrggbbaa)", as in shell/theme/Theme.qml
local function color(s, l, alpha)
    local a = s * math.min(l, 1 - l)
    local function part(n)
        local k = (n + hue * 12) % 12
        return math.floor((l - a * math.max(-1, math.min(k - 3, 9 - k, 1))) * 255 + 0.5)
    end
    return string.format("rgba(%02x%02x%02x%02x)", part(0), part(8), part(4), math.floor(alpha * 255 + 0.5))
end

-- The title bar is the plugin hyprbars. Hyprland loads it after the first reading of this file and then reads the file again.
-- Safe mode goes without it: a plugin runs inside Hyprland, so an error in it could end the whole session.
local plugin = os.getenv("BUBA_HYPRBARS") or ""
if plugin ~= "" and not safe then hl.plugin.load(plugin) end
local bars = not safe and hl.plugin.hyprbars
if bars then
    local ink = dark and "rgba(f6f6f8ff)" or "rgba(16161aff)"
    local solid = blur == "off" and 1 or dark and 0.80 or 0.88
    hl.config({ plugin = { hyprbars = {
        enabled = true,
        bar_height = 30, bar_padding = 9, bar_button_padding = 7,
        bar_color = color(dark and 0.14 or 0.24, dark and 0.09 or 0.95, solid), bar_blur = blur ~= "off",
        col = { text = ink },
        bar_text_font = "Inter", bar_text_size = 10, bar_text_weight = 600,
        bar_buttons_alignment = buttons_left and "left" or "right",
        bar_part_of_window = true, bar_precedence_over_border = true,
        on_double_click = "hyprctl eval 'buba.maximize()'",
    } } })
    local quiet = dark and "rgba(ffffff1f)" or "rgba(00000014)"
    bars.add_button({ bg_color = quiet, fg_color = ink, size = 18, icon = "✕", action = "hyprctl eval 'hl.dispatch(hl.dsp.window.close())'" })
    bars.add_button({ bg_color = quiet, fg_color = ink, size = 18, icon = "▢", action = "hyprctl eval 'buba.maximize()'" })
    bars.add_button({ bg_color = quiet, fg_color = ink, size = 18, icon = "–", action = "hyprctl eval 'buba.minimize()'" })
    hl.window_rule({ name = "own-buttons", match = { class = "^(buba\\..*|hyprpolkitagent)$" }, ["hyprbars:no_bar"] = true })
end

------------------------------------------------------------------ keys
local function run(cmd) return hl.dsp.exec_cmd(cmd) end
local function ui(panel) return run("buba ipc ui toggle " .. panel) end

-- way out; these do not depend on the shell
hl.bind("SUPER + SHIFT + E", hl.dsp.exit(), { desc = "Leave the session" })
hl.bind("SUPER + Return", run(terminal), { desc = "Terminal" })
hl.bind("SUPER + SHIFT + R", run("buba restart"), { desc = "Restart the shell" })
hl.bind("SUPER + SHIFT + B", run("buba safe toggle"), { desc = "Safe mode on or off" })

hl.bind("SUPER + SUPER_L", ui("launcher"), { release = true, desc = "Launcher" })
hl.bind("SUPER + V", ui("clipboard"), { desc = "Clipboard history" })
hl.bind("SUPER + A", ui("quick"), { desc = "Quick settings" })
hl.bind("SUPER + H", ui("home"), { desc = "Home panel" })
hl.bind("SUPER + Escape", ui("power"), { desc = "Power menu" })
hl.bind("XF86PowerOff", ui("power"))
hl.bind("SUPER + L", run("loginctl lock-session"), { desc = "Lock" })
hl.bind("SUPER + E", run(files), { desc = "Files" })
hl.bind("SUPER + I", run("buba settings"), { desc = "Settings" })
hl.bind("SUPER + B", run(browser), { desc = "Browser" })

hl.bind("SUPER + Q", hl.dsp.window.close(), { desc = "Close window" })
hl.bind("ALT + F4", hl.dsp.window.close())
hl.bind("SUPER + M", buba.maximize, { desc = "Maximise, and back" })
hl.bind("SUPER + N", function() buba.minimize() end, { desc = "Minimise" })
hl.bind("SUPER + F", hl.dsp.window.fullscreen(), { desc = "Full screen" })
hl.bind("SUPER + T", hl.dsp.window.float({ action = "toggle" }), { desc = "Float window" })
hl.bind("ALT + Tab", hl.dsp.window.cycle_next(), { desc = "Next window" })
for _, d in ipairs({ "left", "right", "up", "down" }) do
    hl.bind("SUPER + " .. d, hl.dsp.focus({ direction = d }))
    hl.bind("SUPER + SHIFT + " .. d, hl.dsp.window.move({ direction = d }))
end
for i = 1, 9 do
    hl.bind("SUPER + " .. i, hl.dsp.focus({ workspace = i }))
    hl.bind("SUPER + SHIFT + " .. i, hl.dsp.window.move({ workspace = i }))
end
hl.bind("SUPER + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind("SUPER + mouse_up", hl.dsp.focus({ workspace = "e-1" }))
hl.bind("SUPER + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind("SUPER + mouse:273", hl.dsp.window.resize(), { mouse = true })

hl.bind("Print", run("buba shot area"), { desc = "Screenshot an area" })
hl.bind("SHIFT + Print", run("buba shot screen"), { desc = "Screenshot the screen" })
hl.bind("SUPER + SHIFT + S", run("buba shot area"))

local held = { locked = true, repeating = true }
local locked = { locked = true }
hl.bind("XF86AudioRaiseVolume", run("buba ipc volume up"), held)
hl.bind("XF86AudioLowerVolume", run("buba ipc volume down"), held)
hl.bind("XF86AudioMute", run("buba ipc volume mute"), locked)
hl.bind("XF86AudioMicMute", run("buba ipc volume mic"), locked)
hl.bind("XF86MonBrightnessUp", run("buba ipc brightness up"), held)
hl.bind("XF86MonBrightnessDown", run("buba ipc brightness down"), held)
hl.bind("XF86AudioPlay", run("buba ipc media toggle"), locked)
hl.bind("XF86AudioPause", run("buba ipc media toggle"), locked)
hl.bind("XF86AudioNext", run("buba ipc media next"), locked)
hl.bind("XF86AudioPrev", run("buba ipc media previous"), locked)

------------------------------------------------------------------ start
hl.on("hyprland.start", function() hl.exec_cmd("buba start-services") end)

local user = config_dir .. "/user.lua"
if read(user) ~= "" then dofile(user) end
