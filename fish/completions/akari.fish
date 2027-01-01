# Fish completions for akari (akari-shell). Linked to ~/.config/fish/completions/akari.fish.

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
complete -c akari -n "__fish_use_subcommand" -a update -d "Update Akari itself"
complete -c akari -n "__fish_seen_subcommand_from update" -l check -d "Only look for a new version"
complete -c akari -n "__fish_use_subcommand" -a doctor -d "Check the install and report problems"
complete -c akari -n "__fish_use_subcommand" -a hello -d "Open Akari Hello"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from hello" -a list -d "List optional groups and packages"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from hello" -a install -d "Install chosen groups or packages"
complete -c akari -n "__akari_arg_count 3; and __fish_seen_subcommand_from hello; and __fish_seen_subcommand_from list" -l json -d "JSON output"
complete -c akari -n "__akari_arg_count 3; and __fish_seen_subcommand_from hello; and __fish_seen_subcommand_from install" -a "(akari hello list --json 2>/dev/null | jq -r '.groups[] | .id, ((.items // [])[] | .id)' | sort -u)" -d "Group or package"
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
complete -c akari -n "__fish_use_subcommand" -a bar -d "Put on a generated bar"
complete -c akari -n "__fish_use_subcommand" -a bar-style -d "Cycle or set the bar shape"
complete -c akari -n "__fish_use_subcommand" -a preset -d "Apply a bar layout"
complete -c akari -n "__fish_use_subcommand" -a theme -d "Set the colour source"
complete -c akari -n "__fish_use_subcommand" -a looks -d "List, use, save or delete looks"
complete -c akari -n "__fish_use_subcommand" -a get -d "Read a setting, or all of them"
complete -c akari -n "__fish_use_subcommand" -a set -d "Change a setting"
complete -c akari -n "__fish_use_subcommand" -a toggle -d "Flip a true/false setting"
complete -c akari -n "__fish_use_subcommand" -a keys -d "List setting keys"
complete -c akari -n "__fish_use_subcommand" -a describe -d "What settings do and take"
complete -c akari -n "__fish_use_subcommand" -a ai -d "Ask Claude Code or OpenCode"
complete -c akari -n "__fish_use_subcommand" -a skills -d "Teach AI agents about Akari"
complete -c akari -n "__fish_use_subcommand" -a ipc -d "Call a shell IPC method directly"
complete -c akari -n "__fish_use_subcommand" -a help -d "Show help"
complete -c akari -n "__fish_use_subcommand" -a version -d "Show the shell version"

# panel
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from panel" -a launcher -d "App launcher"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from panel" -a controls -d "Quick settings"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from panel" -a dashboard -d "Dashboard"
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
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from panel" -a usage -d "AI usage"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from panel" -a layout -d "Keyboard layout"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from panel" -a locks -d "Caps lock and Num lock"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from panel" -a window -d "Window info"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from panel" -a levels -d "Brightness and volume"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from panel" -a notices -d "Notifications drawer"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from panel" -a tools -d "Quick tools"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from panel" -a wallpapers -d "Wallpaper switcher"

# launcher
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from launcher" -a clipboard -d "Clipboard history"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from launcher" -a emoji -d "Emoji picker"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from launcher" -a translate -d "Translate"

# dashboard
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from dashboard" -a today -d "Today"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from dashboard" -a perf -d "Performance"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from dashboard" -a media -d "Media and lyrics"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from dashboard" -a weather -d "Weather"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from dashboard" -a ai -d "AI chat"

# settings pages
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from settings" -a style -d "Wallpaper & style"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from settings" -a wallpapers -d "Wallpapers"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from settings" -a colours -d "Colours"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from settings" -a fonts -d "Fonts"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from settings" -a looks -d "Saved looks"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from settings" -a desktop -d "Desktop widgets"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from settings" -a network -d "Network"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from settings" -a bluetooth -d "Connected devices"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from settings" -a sound -d "Audio"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from settings" -a mixer -d "App volumes"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from settings" -a displays -d "Displays"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from settings" -a input -d "Input"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from settings" -a pointer -d "Mouse and pointer"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from settings" -a keyboard -d "Keyboard"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from settings" -a keybinds -d "Keybinds"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from settings" -a power -d "Power"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from settings" -a lock -d "Lock and login"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from settings" -a updates -d "Updates"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from settings" -a panels -d "Panels"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from settings" -a dashboard -d "Dashboard"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from settings" -a bar -d "Bar"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from settings" -a barLauncher -d "App launcher"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from settings" -a barSpaces -d "Workspaces"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from settings" -a barTitle -d "Window title"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from settings" -a barTray -d "System tray"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from settings" -a barStatus -d "Status icons"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from settings" -a barClock -d "Clock"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from settings" -a dock -d "Dock"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from settings" -a launcher -d "App launcher"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from settings" -a windows -d "Windows"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from settings" -a apps -d "Apps"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from settings" -a services -d "Services"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from settings" -a notifications -d "Notifications"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from settings" -a region -d "Language & region"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from settings" -a ai -d "AI"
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
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from bar-style" -a frame -d "Frame"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from bar-style" -a island -d "Island"

# preset
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from preset" -a "(akari preset list 2>/dev/null | string replace -rf '^[ *]+(\S+)\s+(.*)\$' '\$1\t\$2')"

# theme
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from theme" -a "(akari theme list 2>/dev/null | string replace -rf '^[ *]+(\S+)\s+(.*)\$' '\$1\t\$2')"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from theme" -a check -d "Check a theme of your own"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from theme" -a delete -d "Delete a theme of your own"
complete -c akari -n "__akari_arg_count 3; and __fish_seen_subcommand_from theme; and __fish_seen_subcommand_from check delete" -a "(path basename -E ~/.config/akari/themes/*.json 2>/dev/null)" -d "Your theme"

# generated bars
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from bar" -a "(akari bar list 2>/dev/null | string replace -rf '^[ *]+(\S+)\s+(.*)\$' '\$1\t\$2')"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from bar" -a check -d "Check a generated bar"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from bar" -a delete -d "Delete a generated bar"
complete -c akari -n "__akari_arg_count 3; and __fish_seen_subcommand_from bar; and __fish_seen_subcommand_from check delete" -a "(path basename -E ~/.config/akari/bars/*.json 2>/dev/null)" -d "Generated bar"

# ai and skills
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from ai" -a bar -d "Make a bar"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from ai" -a theme -d "Make a theme"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from ai" -a look -d "Make a whole look"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from ai" -a ask -d "Change or explain anything in the shell"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from skills" -a list -d "Which skills are installed"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from skills" -a install -d "Add them to Claude Code and OpenCode"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from skills" -a remove -d "Take them out again"

# looks
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from looks" -a list -d "List saved looks"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from looks" -a use -d "Apply a saved look"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from looks" -a save -d "Save the current look"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from looks" -a delete -d "Delete a saved look"
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from looks" -a "(akari looks list 2>/dev/null)" -d "Saved look"
complete -c akari -n "__akari_arg_count 3; and __fish_seen_subcommand_from looks use delete" -a "(akari looks list 2>/dev/null)" -d "Saved look"

# settings keys
complete -c akari -n "__akari_arg_count 2; and __fish_seen_subcommand_from get set toggle keys describe" -a "(akari keys 2>/dev/null)" -d "Setting"
