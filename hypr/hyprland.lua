-- Hyprland, for the Akari shell. Copied to ~/.config/hypr/hyprland.lua by install.sh.
-- akari.lua is written by the settings app: screens, input, look, animations and your shortcuts.
-- Add your own lines at the bottom; they win over the settings app.

hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })

hl.env("XDG_CURRENT_DESKTOP", "Hyprland")
hl.env("QT_QPA_PLATFORM", "wayland;xcb")
hl.env("QT_QPA_PLATFORMTHEME", "gtk3")
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto")

hl.on("hyprland.start", function()
  hl.exec_cmd("dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP HYPRLAND_INSTANCE_SIGNATURE")
  hl.exec_cmd("systemctl --user start hyprpolkitagent")
  hl.exec_cmd("qs -c akari")
end)

hl.config({ dwindle = { preserve_split = true } })

require("akari")

local mod = "SUPER"
for _, d in ipairs({ "left", "right", "up", "down" }) do
  hl.bind(mod .. " + " .. d, hl.dsp.focus({ direction = d }))
  hl.bind(mod .. " + SHIFT + " .. d, hl.dsp.window.move({ direction = d }))
end
for i = 1, 10 do
  local key = i % 10
  hl.bind(mod .. " + " .. key, hl.dsp.focus({ workspace = i }))
  hl.bind(mod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
end
hl.bind(mod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mod .. " + mouse_up", hl.dsp.focus({ workspace = "e-1" }))
hl.bind(mod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind(mod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })
-- If the shell ever gets stuck: restart it.
hl.bind(mod .. " + CTRL + R", hl.dsp.exec_cmd("qs -c akari kill; qs -c akari"))

-- Your own lines go here.
