-- Hyprland, for the Akari shell. Copied to ~/.config/hypr by install.sh, with modules/ and custom.lua.
-- Each line loads one file from this folder. Put -- in front of one to leave it out.
require("modules.monitors")
require("modules.env")
require("modules.autostart")
require("modules.layout")

-- Written by the settings app, in akari/: screens, pointer, input, look, animations, rules and your shortcuts.
require("akari")

-- The rest of your binds are in Settings > Shortcuts.
require("modules.workspaces")
require("modules.mouse")
require("modules.media")

require("custom")
