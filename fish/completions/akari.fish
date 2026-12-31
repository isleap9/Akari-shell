# Fish completions for akari (isleap-shell). Linked to ~/.config/fish/completions/akari.fish.

function __akari_arg_count
    set -l tokens (commandline -opc)
    test (count $tokens) -eq $argv[1]
end

complete -c akari -f
complete -c akari -n "__fish_use_subcommand" -s h -l help -d "Show help"
complete -c akari -n "__fish_use_subcommand" -s V -l version -d "Show version"

complete -c akari -n "__fish_use_subcommand" -a start -d "Start the shell in the background"
complete -c akari -n "__fish_use_subcommand" -a stop -d "Stop the shell"
complete -c akari -n "__fish_use_subcommand" -a restart -d "Restart the shell"
complete -c akari -n "__fish_use_subcommand" -a status -d "Show whether the shell is running"
complete -c akari -n "__fish_use_subcommand" -a panel -d "Toggle a panel"
complete -c akari -n "__fish_use_subcommand" -a close -d "Close the open panel"
complete -c akari -n "__fish_use_subcommand" -a launcher -d "Open the launcher"
complete -c akari -n "__fish_use_subcommand" -a dashboard -d "Open the dashboard"
complete -c akari -n "__fish_use_subcommand" -a controls -d "Toggle quick settings"
complete -c akari -n "__fish_use_subcommand" -a overview -d "Toggle the workspace overview"
complete -c akari -n "__fish_use_subcommand" -a settings -d "Toggle Settings or jump to a page"
complete -c akari -n "__fish_use_subcommand" -a pages -d "List Settings pages"
complete -c akari -n "__fish_use_subcommand" -a tray -d "Open a tray item's menu"
complete -c akari -n "__fish_use_subcommand" -a arrange -d "Toggle desktop widget arranging"
complete -c akari -n "__fish_use_subcommand" -a lock -d "Lock the screen"
complete -c akari -n "__fish_use_subcommand" -a record -d "Record the screen"
complete -c akari -n "__fish_use_subcommand" -a grab -d "Copy text or a QR code from a screen region"
complete -c akari -n "__fish_use_subcommand" -a brightness -d "Change brightness by a percentage"
complete -c akari -n "__fish_use_subcommand" -a wallpaper -d "Switch to the next wallpaper"
complete -c akari -n "__fish_use_subcommand" -a bar-style -d "Cycle or set the bar shape"
complete -c akari -n "__fish_use_subcommand" -a preset -d "Apply a bar layout"
complete -c akari -n "__fish_use_subcommand" -a theme -d "Set the colour source"
complete -c akari -n "__fish_use_subcommand" -a looks -d "List, use, save or delete looks"
complete -c akari -n "__fish_use_subcommand" -a get -d "Read a setting, or all of them"
complete -c akari -n "__fish_use_subcommand" -a set -d "Change a setting"
complete -c akari -n "__fish_use_subcommand" -a toggle -d "Flip a true/false setting"
complete -c akari -n "__fish_use_subcommand" -a keys -d "List setting keys"
complete -c akari -n "__fish_use_subcommand" -a ipc -d "Call a shell IPC method directly"
complete -c akari -n "__fish_use_subcommand" -a help -d "Show help"
complete -c akari -n "__fish_use_subcommand" -a version -d "Show the shell version"

# panel
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from panel" -a launcher -d "App launcher"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from panel" -a controls -d "Quick settings"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from panel" -a calendar -d "Dashboard"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from panel" -a media -d "Now playing"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from panel" -a session -d "Power menu"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from panel" -a overview -d "Workspace overview"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from panel" -a capture -d "Capture menu"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from panel" -a keys -d "Keybind cheatsheet"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from panel" -a shelf -d "File shelf"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from panel" -a mirror -d "Webcam mirror"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from panel" -a ai -d "Assistant"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from panel" -a net -d "Network list"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from panel" -a blue -d "Bluetooth list"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from panel" -a sound -d "Sound levels"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from panel" -a battery -d "Battery"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from panel" -a layout -d "Keyboard layout"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from panel" -a window -d "Window info"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from panel" -a levels -d "Brightness and volume"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from panel" -a notices -d "Notifications drawer"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from panel" -a tools -d "Quick tools"

# launcher
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from launcher" -a clipboard -d "Clipboard history"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from launcher" -a emoji -d "Emoji picker"

# dashboard
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from dashboard" -a today -d "Today"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from dashboard" -a perf -d "Performance"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from dashboard" -a media -d "Media and lyrics"

# settings pages
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from settings" -a network -d "Network"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from settings" -a bluetooth -d "Bluetooth"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from settings" -a displays -d "Displays"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from settings" -a sound -d "Sound"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from settings" -a pointer -d "Mouse and pointer"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from settings" -a keyboard -d "Keyboard"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from settings" -a keybinds -d "Keybinds"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from settings" -a fonts -d "Fonts"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from settings" -a appearance -d "Appearance"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from settings" -a looks -d "Saved looks"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from settings" -a wallpaper -d "Wallpaper"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from settings" -a desktop -d "Desktop widgets"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from settings" -a lock -d "Lock screen"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from settings" -a login -d "Login screen"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from settings" -a bar -d "Bar"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from settings" -a dock -d "Dock"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from settings" -a notifications -d "Notifications"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from settings" -a windows -d "Windows"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from settings" -a power -d "Power"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from settings" -a launcher -d "App launcher"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from settings" -a apps -d "Default apps"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from settings" -a capture -d "Capture"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from settings" -a assistant -d "Assistant"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from settings" -a weather -d "Weather"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from settings" -a date -d "Date and time"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from settings" -a about -d "About"

# record
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from record" -a screen -d "Toggle screen recording"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from record" -a area -d "Toggle area recording"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from record" -a stop -d "Stop recording"

# grab
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from grab" -a text -d "Copy text from the screen"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from grab" -a code -d "Read a QR code"

# bar-style
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from bar-style" -a next -d "Next bar shape"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from bar-style" -a live -d "Live"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from bar-style" -a frame -d "Frame"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from bar-style" -a hug -d "Hug"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from bar-style" -a full -d "Full"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from bar-style" -a floating -d "Floating"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from bar-style" -a split -d "Split"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from bar-style" -a island -d "Island"

# preset
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from preset" -a live -d "Live"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from preset" -a frame -d "Frame"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from preset" -a hug -d "Hug"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from preset" -a island -d "Island"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from preset" -a before -d "The layout you had before"

# theme
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from theme" -a wallpaper -d "From wallpaper"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from theme" -a accent -d "Accent"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from theme" -a eink -d "E-Ink"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from theme" -a mocha -d "Mocha"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from theme" -a tokyo -d "Tokyo"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from theme" -a gruvbox -d "Gruvbox"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from theme" -a rose -d "Rosé"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from theme" -a carbon -d "Carbon"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from theme" -a latte -d "Latte"

# looks
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from looks" -a list -d "List saved looks"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from looks" -a use -d "Apply a saved look"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from looks" -a save -d "Save the current look"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from looks" -a delete -d "Delete a saved look"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from looks" -a "(akari looks list 2>/dev/null)" -d "Saved look"
complete -c akari -n "__akari_arg_count 3; and __fish_seen_subcommand_from looks use delete" -a "(akari looks list 2>/dev/null)" -d "Saved look"

# settings keys
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from get set toggle keys" -a "(akari keys 2>/dev/null)" -d "Setting"
