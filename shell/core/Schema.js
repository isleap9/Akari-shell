.pragma library
// Every setting lives here once: page, label, control and default.
// Add a row and it appears in Settings, gets saved, and is readable as Cfg.o.<key>.
//
// t: switch | range | pick | text | color      k: key       n: name     s: hint
// d: default    o: [[value, label], ...] or a source name    when: only shown if that key is truthy

function sw(k, n, d, s, x) { return Object.assign({ t: "switch", k: k, n: n, d: d, s: s || "" }, x || {}) }
function rg(k, n, d, min, max, u, s, x) { return Object.assign({ t: "range", k: k, n: n, d: d, min: min, max: max, u: u || "", s: s || "", step: 1 }, x || {}) }
function pk(k, n, d, o, s, x) { return Object.assign({ t: "pick", k: k, n: n, d: d, o: o, s: s || "" }, x || {}) }
function tx(k, n, d, s, x) { return Object.assign({ t: "text", k: k, n: n, d: d, s: s || "" }, x || {}) }
function cl(k, n, d, s, x) { return Object.assign({ t: "color", k: k, n: n, d: d, s: s || "" }, x || {}) }

var EDGES = [["top", "Top"], ["bottom", "Bottom"], ["left", "Left"], ["right", "Right"]]
var SCREENS = [["all", "All displays"], ["main", "Main display"]]

// hero = a custom block at the top of the page (see Heroes.qml)
// When opening by pointing is on, for the widgets of the bar.
// CUT: bars that leave part of the edge thin. NOTCHED: those whose length is free.
// Colours a bar icon can have, by their names in Theme.
var INKS = [["fg", "Text"], ["dim", "Soft"], ["accent", "Accent"], ["second", "Secondary"], ["third", "Tertiary"], ["bad", "Red"]]
var CUT = "bar.style=island|bar.shape=tabs|bar.shape=ends|bar.shape=notch", NOTCHED = "bar.style=island&bar.shape=full|bar.shape=notch"
var POINT = "bar.style=frame&bar.hover|bar.style=island&bar.islandHover"
var PAGES = [
  { id: "network", icon: "wifi", n: "Network", hero: "network", groups: [] },
  { id: "bluetooth", icon: "bluetooth", n: "Bluetooth", hero: "bluetooth", groups: [] },
  { id: "displays", icon: "monitor", n: "Displays", hero: "displays", groups: [
    { n: "All displays", rows: [
      pk("displays.vrr", "Variable refresh rate", 2, [[0, "Off"], [1, "Always"], [2, "Fullscreen only"], [3, "Games and video"]]),
      sw("displays.tearing", "Allow tearing in games", false, "Lower latency in fullscreen"),
      sw("displays.ddc", "Set monitor brightness", true, "External monitors, through ddcutil. The sliders are in the sidebar") ] },
    { n: "Night light", rows: [
      sw("night.on", "Night light", false),
      rg("night.temp", "Warmth", 4200, 2000, 6500, " K", "Lower is warmer", { step: 100 }),
      sw("night.schedule", "Only at certain hours", false),
      rg("night.from", "Starts at", 20, 0, 23, ":00", "", { when: "night.schedule" }),
      rg("night.to", "Ends at", 7, 0, 23, ":00", "", { when: "night.schedule" }) ] } ] },
  { id: "sound", icon: "volume_up", n: "Sound", hero: "sound", groups: [
    { n: "Behaviour", rows: [
      sw("sound.boost", "Allow above 100%", false, "Can distort"),
      rg("sound.step", "Volume key step", 5, 1, 20, "%"),
      sw("sound.osd", "Show the level when it changes", true) ] },
    { n: "Media", rows: [
      sw("media.colors", "Colours from the album cover", true, "For the music panels, the song in the bar and its glow"),
      sw("media.lyrics", "Synced lyrics", true, "Sends the song and artist to lrclib.net") ] } ] },
  { id: "dictation", icon: "speech_to_text", n: "Dictation", hero: "dictation", groups: [
    { n: "Behaviour", rows: [
      pk("dictate.lang", "Language", "auto", [["auto", "Detect"], ["en", "English"], ["it", "Italian"], ["de", "German"], ["fr", "French"], ["es", "Spanish"], ["pt", "Portuguese"], ["nl", "Dutch"], ["pl", "Polish"], ["ru", "Russian"], ["uk", "Ukrainian"], ["tr", "Turkish"], ["ja", "Japanese"], ["zh", "Chinese"], ["ko", "Korean"]], "Detect lets you switch languages from one time to the next"),
      pk("dictate.keep", "Free the graphics memory", 5, [[1, "After a minute"], [5, "After 5 minutes"], [30, "After 30 minutes"]], "It holds about 1 GB. Loading it again takes half a second"),
      sw("status.talk", "Show it in the bar", true, "With the status icons, only while it listens") ] } ] },
  { id: "pointer", icon: "mouse", n: "Mouse and pointer", hero: "pointer", groups: [
    { n: "Pointer", rows: [
      rg("pointer.size", "Size", 24, 16, 96, " px", "", { step: 4 }),
      sw("pointer.hideTyping", "Hide while typing", false),
      rg("pointer.hideAfter", "Hide when still", 0, 0, 20, " s", "0 keeps it visible") ] },
    { n: "Mouse", rows: [
      rg("mouse.speed", "Speed", 0, -100, 100, "%"),
      pk("mouse.accel", "Acceleration", "flat", [["flat", "Off"], ["adaptive", "Adaptive"], ["", "Device default"]], "Off is best for aiming"),
      rg("mouse.scroll", "Scroll speed", 1, 0.2, 5, "×", "", { step: 0.1 }),
      sw("mouse.natural", "Natural scrolling", false),
      sw("mouse.left", "Left-handed", false),
      pk("mouse.focus", "Focus follows", 1, [[1, "The pointer"], [0, "Clicks"]]) ] },
    { n: "Touchpad", rows: [
      sw("touchpad.tap", "Tap to click", true),
      sw("touchpad.natural", "Natural scrolling", true),
      sw("touchpad.typing", "Ignore while typing", true),
      pk("touchpad.swipe", "Swipe between workspaces", 3, [[0, "Off"], [3, "Three fingers"], [4, "Four fingers"]]) ] } ] },
  { id: "keyboard", icon: "keyboard", n: "Keyboard", groups: [
    { n: "Layout", rows: [
      pk("keyboard.layout", "Layout", "us", "layouts"),
      pk("keyboard.layout2", "Second layout", "", "layouts2", "The bar shows which one is on"),
      pk("keyboard.toggle", "Switch layout with", "grp:alt_shift_toggle", [["grp:alt_shift_toggle", "Alt + Shift"], ["grp:ctrl_shift_toggle", "Ctrl + Shift"], ["grp:shifts_toggle", "Both Shifts"], ["grp:caps_toggle", "Caps Lock"]], "", { when: "keyboard.layout2" }),
      tx("keyboard.variant", "Variant", "", "For example intl. Leave empty for the standard one"),
      tx("keyboard.options", "Options", "", "For example caps:escape") ] },
    { n: "Typing", rows: [
      rg("keyboard.rate", "Repeat rate", 30, 5, 100, "/s"),
      rg("keyboard.delay", "Repeat delay", 350, 100, 1000, " ms", "", { step: 10 }),
      sw("keyboard.numlock", "Num Lock at login", true) ] } ] },
  { id: "keybinds", icon: "keyboard_command_key", n: "Keybinds", hero: "keybinds", groups: [] },
  { id: "fonts", icon: "text_fields", n: "Fonts", hero: "fonts", groups: [
    { n: "Families", rows: [
      pk("fonts.ui", "Interface", "Google Sans", "fonts", "Shell, GTK and Qt apps"),
      pk("fonts.doc", "Documents", "Noto Sans", "fonts"),
      pk("fonts.mono", "Monospace", "JetBrainsMono Nerd Font", "fonts", "Terminal and editors") ] },
    { n: "Size", rows: [
      rg("fonts.size", "Shell text size", 15, 11, 22, " px"),
      rg("fonts.apps", "App text size", 11, 8, 18, " pt"),
      rg("fonts.scale", "App text scaling", 1, 0.75, 2, "×", "", { step: 0.05 }) ] },
    { n: "Rendering", rows: [
      pk("fonts.aa", "Smoothing", "grayscale", [["rgba", "Subpixel"], ["grayscale", "Greyscale"], ["none", "Off"]]),
      pk("fonts.hint", "Hinting", "slight", [["none", "None"], ["slight", "Slight"], ["medium", "Medium"], ["full", "Full"]]),
      pk("fonts.rgb", "Subpixel order", "rgb", [["rgb", "RGB"], ["bgr", "BGR"], ["vrgb", "Vertical RGB"], ["vbgr", "Vertical BGR"]]) ] } ] },
  { id: "appearance", icon: "palette", n: "Appearance", hero: "themes", groups: [
    { n: "Colour", rows: [
      pk("theme.mode", "Mode", "wallpaper", [["wallpaper", "Match wallpaper"], ["dark", "Dark"], ["light", "Light"], ["auto", "Light by day"]], "For the wallpaper and accent themes"),
      pk("theme.tone", "Palette style", "auto", [["auto", "Match wallpaper"], ["neutral", "Neutral"], ["tonal", "Tonal spot"], ["vivid", "Vibrant"], ["expressive", "Expressive"], ["fidelity", "Fidelity"], ["content", "Content"], ["rainbow", "Rainbow"], ["fruitsalad", "Fruit salad"], ["monochrome", "Monochrome"]], "Material dynamic colour scheme, like Matugen's variants"),
      cl("theme.accent", "Your accent", "#b3c7ec", "Used by the Accent theme"),
      sw("theme.apps", "Colour apps too", true, "GTK apps such as Thunar, plus Kitty, fish, btop, cava, VS Code and KDE apps"),
      sw("theme.spotify", "Spotify too", false, "Needs Spicetify. It changes Spotify's own files", { when: "theme.apps" }) ] },
    { n: "Surfaces", rows: [
      rg("look.radius", "Roundness", 28, 0, 40, " px"),
      rg("look.opacity", "Opacity", 100, 40, 100, "%", "Bar, panels, dock, notifications, Settings, Kitty and Thunar"),
      sw("look.blur", "Blur behind", true, "Shows when opacity is under 100%"),
      rg("look.gap", "Spacing", 10, 4, 20, " px"),
      pk("look.shape", "Icon shapes", "cookie", [["cookie", "Cookie"], ["clover", "Clover"], ["sunny", "Sunny"], ["burst", "Burst"], ["circle", "Circle"]], "Behind the launcher, album art and notifications"),
      pk("look.lamp", "Lamplight", "soft", [["off", "Off"], ["soft", "Soft"], ["bright", "Bright"]], "A glow around the bar that brightens when something happens"),
      sw("look.lampDay", "Lamplight follows the day", false, "Pale at noon, orange at sunset, low at night. Off keeps your theme's colour", { when: "look.lamp=soft|look.lamp=bright" }),
      sw("look.colorful", "Colourful widgets", true, "Off keeps the bar to one accent"),
      sw("look.border", "Thin outline", true, "Around panels and popups"),
      sw("look.ripple", "Ripples", true, "The wave when you press something") ] },
    { n: "Icons", rows: [
      pk("icons.apps", "App icon theme", "Papirus-Dark", "icons", "Restart the shell to see it here"),
      pk("icons.style", "Shell icons", "Rounded", [["Rounded", "Rounded"], ["Outlined", "Outlined"], ["Sharp", "Sharp"]]),
      rg("icons.weight", "Icon weight", 400, 100, 700, "", "", { step: 100 }),
      sw("icons.fill", "Always filled", false) ] },
    { n: "Motion", rows: [
      rg("motion.speed", "Animation length", 100, 0, 250, "%", "0 turns animations off", { step: 10 }),
      rg("motion.bounce", "Bounce", 35, 0, 100, "%") ] } ] },
  { id: "looks", icon: "style", n: "Saved looks", hero: "looks", groups: [] },
  { id: "wallpaper", icon: "wallpaper", n: "Wallpaper", hero: "wallpaper", groups: [
    { n: "Wallpaper", rows: [
      tx("wall.dir", "Folder", "~/Pictures/Wallpapers"),
      pk("wall.fit", "Fit", "crop", [["crop", "Fill"], ["fit", "Fit"], ["pad", "Centre"], ["tile", "Tile"]]),
      pk("wall.anim", "Transition", "circle", [["circle", "Circle"], ["fade", "Fade"], ["slide", "Slide"], ["none", "None"]]),
      sw("wall.rest", "Pause videos behind windows", false, "They always pause in fullscreen and game mode"),
      sw("wall.byTime", "Follow the time of day", false, "On every screen. The colours follow too, if they come from the wallpaper. One you pick yourself stays until the next part of the day"),
      tx("wall.morning", "Morning", "", "From 6:00. Leave one empty to keep the wallpaper before it", { browse: true, when: "wall.byTime" }),
      tx("wall.day", "Day", "", "From 10:00", { browse: true, when: "wall.byTime" }),
      tx("wall.evening", "Evening", "", "From 18:00", { browse: true, when: "wall.byTime" }),
      tx("wall.night", "Night", "", "From 22:00", { browse: true, when: "wall.byTime" }),
      sw("wall.show", "Change automatically", false, "", { when: "wall.byTime=false" }),
      rg("wall.every", "Every", 30, 1, 240, " min", "", { when: "wall.show" }) ] },
    { n: "Movement", rows: [
      sw("wall.slide", "Slide between workspaces", false, "The wallpaper moves a little to the side. It is enlarged for that", { when: "wall.fit=crop" }),
      rg("wall.slideBy", "How far", 2, 0.5, 5, "%", "Of the screen, for each workspace", { step: 0.5, when: "wall.slide&wall.fit=crop" }),
      pk("wall.sky", "Rain and snow", "off", [["off", "Off"], ["real", "When it really falls"], ["rain", "Always rain"], ["snow", "Always snow"]], "On an empty workspace only, and never in games, because it keeps the graphics card busy. The real weather needs Weather to be on") ] } ] },
  { id: "desktop", icon: "widgets", n: "Desktop widgets", hero: "desktop", groups: [
    { n: "Widgets", rows: [
      sw("desk.on", "Show widgets on the wallpaper", true),
      pk("desk.screens", "Show on", "main", SCREENS),
      tx("desk.photo", "Picture", "", "The file the Picture widget shows", { browse: true }),
      sw("desk.grid", "Show grid while arranging", true, "Snap widgets to it"),
      rg("desk.gridSize", "Grid size", 40, 20, 120, " px", "", { step: 10, when: "desk.grid" }),
      sw("desk.lyrics", "Show lyrics with the visualiser", true, "Synced with the song"),
      pk("desk.lyricsStyle", "Lyrics as", "small", [["small", "Small text"], ["large", "Centrepiece"]], "Small ones sit between the visualiser's bars. As a centrepiece, the line being sung fills the wallpaper", { when: "desk.lyrics" }),
      pk("desk.lyricsPlace", "Place of large lyrics", "left", [["left", "Left"], ["center", "Middle"], ["right", "Right"]], "", { when: "desk.lyrics&desk.lyricsStyle=large" }) ] },
    { n: "Clock", rows: [
      pk("desk.clock", "Style", "date", [["date", "Beside the date"], ["stacked", "Stacked"], ["line", "One line"], ["analog", "Hands"], ["outline", "Outlined"], ["thin", "Very thin"], ["words", "In words"], ["fill", "Filling up"]], "Filling up is empty on the hour and full at the next"),
      rg("desk.scale", "Scale", 1, 0.5, 3, "×", "Size of the clock on the wallpaper", { step: 0.05 }),
      sw("desk.bg", "Background", false, "Put a card behind it"),
      sw("desk.blur", "Blur the wallpaper", true, "Behind the card", { when: "desk.bg" }),
      rg("desk.opacity", "Background opacity", 70, 0, 100, "%", "", { when: "desk.bg" }),
      sw("desk.invert", "Invert colours", false, "Use the container palette instead"),
      sw("desk.shadow", "Shadow", true),
      rg("desk.shadowBlur", "Shadow blur", 0.4, 0, 1, "", "", { step: 0.05, when: "desk.shadow" }),
      rg("desk.shadowOpacity", "Shadow opacity", 70, 0, 100, "%", "", { when: "desk.shadow" }) ] },
    // SetDepth.qml shows what it still needs, right below.
    { n: "Behind the picture", rows: [
      sw("desk.behind", "Clock behind the picture", false, "The person or character on the wallpaper stands in front of it. Only when enough of it stays readable") ] } ] },
  { id: "lock", icon: "lock", n: "Lock screen", groups: [
    { n: "Lock screen", rows: [
      pk("lock.app", "Lock with", "shell", [["shell", "This shell"], ["hyprlock", "Hyprlock"]]),
      pk("lock.clock", "Clock", "shapes", [["shapes", "Two shapes"], ["stacked", "Stacked"], ["line", "One line"], ["analog", "Hands"], ["outline", "Outlined"], ["thin", "Very thin"], ["words", "In words"], ["fill", "Filling up"]], "On the login screen too"),
      rg("lock.blur", "Blur", 70, 0, 100, "%"),
      sw("lock.media", "Music controls", true),
      sw("lock.notifs", "Number of notifications", true, "Never what they say"),
      pk("lock.pam", "Password check", "login", [["login", "login"], ["hyprlock", "hyprlock"], ["system-auth", "system-auth"]], "The file in /etc/pam.d. Leave it unless unlocking fails") ] } ] },
  { id: "login", icon: "login", n: "Login screen", hero: "login", groups: [
    { n: "Look", rows: [
      sw("login.wall", "Use your wallpaper", true, "Off shows a plain colour"),
      rg("login.blur", "Blur", 48, 0, 64, "", "", { when: "login.wall" }),
      rg("login.dim", "Darken", 25, 0, 80, "%", "", { when: "login.wall" }),
      tx("login.greeting", "Greeting", "", "Shown under your name") ] } ] },
  { id: "bar", icon: "toolbar", n: "Bar", hero: "bar", groups: [
    { n: "Bar", rows: [
      pk("bar.screens", "Show on", "all", SCREENS),
      pk("bar.rest", "On an empty workspace", "same", [["same", "Stay the same"], ["frame", "Frame"], ["tabs", "Tabs"], ["ends", "Ends"], ["notch", "Notch"], ["island", "Island"], ["pills", "Pills"]], "The look it takes until you open a window"),
      sw("bar.hide", "Hide automatically", false, "Point at its edge to bring it back") ] },
    { n: "Widget style", rows: [
      pk("bar.pills", "Behind the widgets", "mixed", [["tonal", "Tonal"], ["quiet", "Quiet"], ["mixed", "Mixed"], ["own", "Each by itself"]], "Tonal puts a pill behind all of them, Quiet behind none, Mixed only behind the main ones") ] },
    { n: "Size and shape", rows: [
      rg("bar.size", "Thickness", 60, 32, 96, " px"),
      rg("bar.radius", "Roundness", 25, 0, 48, " px"),
      rg("bar.rim", "Frame around the screen", 10, 0, 60, " px", "", { when: "bar.rims=false" }),
      sw("bar.rims", "Size each side by itself", false, "The frame's four sides"),
      rg("bar.rimTop", "Top", 10, 0, 60, " px", "", { when: "bar.rims" }),
      rg("bar.rimBottom", "Bottom", 10, 0, 60, " px", "", { when: "bar.rims" }),
      rg("bar.rimLeft", "Left", 10, 0, 60, " px", "", { when: "bar.rims" }),
      rg("bar.rimRight", "Right", 10, 0, 60, " px", "", { when: "bar.rims" }),
      rg("bar.air", "Space between widgets", 8, 0, 24, " px"),
      sw("bar.shadow", "Shadow", true, "Off in game mode") ] },
    // What only some of the looks use. Settings > Bar links to these as "Options for ...".
    { n: "Only for this look", rows: [
      sw("bar.clear", "Keep windows clear of the bar", true, "Off lets them fill the space between its bulges", { when: CUT }),
      rg("bar.gap", "Gap from the frame", 8, 0, 40, " px", "", { when: "bar.style=island" }),
      rg("bar.length", "Shortest length", 0, 0, 100, "%", "Of the screen. 0 fits its widgets", { when: NOTCHED }),
      pk("bar.place", "Place", "center", [["start", "Start"], ["center", "Middle"], ["end", "End"]], "Along its edge", { when: NOTCHED }),
      rg("bar.space", "Space between start, middle and end", 0, 0, 200, " px", "", { when: NOTCHED }),
      sw("bar.compact", "Shrink until you point at it", false, "Keeps only the middle widgets, or the first ones if the middle is empty", { when: "look=island|look=pills" }) ] },
    { n: "Pointing", rows: [
      sw("bar.hover", "Open by pointing", true, "Off opens panels with a click or a shortcut"),
      sw("bar.islandHover", "Open by pointing at the island", false, "Its widgets. Off opens their panels with a click", { when: "bar.style=island" }) ] },
    { n: "Opens when you point at", rows: [
      sw("drawers.statusHover", "Status icons", true, "Their small panels", { when: POINT }),
      sw("drawers.updatesHover", "Updates", false, "What is waiting", { when: POINT }),
      sw("drawers.aiHover", "AI usage", true, "The limits of your plans", { when: POINT }),
      sw("drawers.levelsHover", "Volume and brightness", true, "The side of the screen", { when: "bar.hover" }),
      sw("drawers.sidebarHover", "Sidebar", false, "The top of its side", { when: "bar.hover" }),
      sw("drawers.launcherHover", "Launcher", false, "The bottom edge. Off opens it by dragging up", { when: "bar.hover" }),
      sw("drawers.toolsHover", "Tools", true, "The bottom corner", { when: "bar.hover" }) ] },
    { n: "What the bar shows", rows: [
      pk("bar.controls", "Quick settings as", "sidebar", [["sidebar", "Sidebar"], ["panel", "Panel"]]),
      sw("notif.island", "Notifications come out of the bar", true, "Off shows them in a corner of the screen"),
      sw("bar.shelf", "Catch files dragged onto the bar", true, "They wait on the shelf until you drag them out") ] },
    { n: "Hot corners", rows: [
      pk("corners.tl", "Top left", "", "corners"), pk("corners.tr", "Top right", "", "corners"),
      pk("corners.bl", "Bottom left", "", "corners"), pk("corners.br", "Bottom right", "", "corners"),
      rg("corners.wait", "Rest there for", 200, 50, 1000, " ms", "Longer makes it harder to set one off by accident", { step: 50, when: "corners.tl|corners.tr|corners.bl|corners.br" }) ] },
    { n: "Advanced", rows: [
      rg("drawers.launcherDrag", "Distance to pull out the launcher", 50, 0, 200, " px", "", { step: 5, spin: true }),
      rg("drawers.sidebarDrag", "Distance to pull out the sidebar", 80, 0, 200, " px", "", { step: 5, spin: true }),
      rg("drawers.powerDrag", "Distance to pull out the power menu", 30, 0, 200, " px", "", { step: 5, spin: true }),
      rg("drawers.barDrag", "Distance to pull out a hidden bar", 20, 0, 200, " px", "", { step: 5, spin: true, when: "bar.hide" }) ] },
    { n: "Workspaces", rows: [
      pk("bar.spaces", "Show them as", "shapes", [["icons", "App icons"], ["shapes", "Shapes"], ["symbols", "Symbols"], ["dots", "Dots"], ["numbers", "Numbers"], ["maps", "Window maps"]]),
      rg("bar.minSpaces", "Always show", 5, 1, 10, " workspaces") ] },
    { n: "Clock", rows: [
      pk("bar.clock", "Time", "HH:mm", [["HH:mm", "24-hour"], ["HH:mm:ss", "24-hour with seconds"], ["h:mm AP", "12-hour"]]),
      pk("bar.date", "Date", "", [["", "Hidden"], ["ddd, dd/MM", "Wed, 30/12"], ["ddd d", "Wed 30"], ["ddd d MMM", "Wed 30 Dec"], ["dd/MM", "30/12"]]),
      sw("bar.clockBg", "Background", false, "Draw a pill behind the clock", { when: "bar.pills=own" }),
      sw("bar.clockRecolour", "Use the accent colour", false) ] },
    { n: "Updates icon", rows: [
      sw("bar.updatesBg", "Background", true, "Draw a pill behind the icon. Waiting updates always have one", { when: "bar.pills=own" }),
      pk("bar.updatesColor", "Colour", "fg", INKS, "From your theme") ] },
    { n: "Power button", rows: [
      sw("bar.powerBg", "Background", false, "Draw a pill behind the icon", { when: "bar.pills=own" }),
      pk("bar.powerColor", "Colour", "dim", INKS, "It turns red when you point at it") ] },
    { n: "Window title", rows: [
      rg("bar.titleMax", "Longest title", 260, 80, 800, " px") ] },
    { n: "App launcher", rows: [
      sw("launcher.background", "Background", false, "Draw a pill behind the icon", { when: "bar.pills=own" }),
      sw("launcher.recolour", "Recolour icons", false, "Tint it with the theme accent"),
      tx("launcher.icon", "Icon", "", "A name from fonts.google.com/icons. Empty shows the Arch logo") ] },
    { n: "System tray", rows: [
      sw("tray.background", "Background", false, "Draw a pill behind the icons", { when: "bar.pills=own" }),
      sw("tray.recolour", "Recolour icons", false, "Tint them with the theme accent"),
      sw("tray.compact", "Compact", false, "Show one arrow until you click the tray"),
      sw("tray.popouts", "Menus on hover", true, "Needs opening by pointing") ] },
    { n: "Status icons", rows: [
      sw("status.background", "Background", true, "Draw a pill behind the icons", { when: "bar.pills=own" }),
      sw("status.inUse", "Microphone and camera in use", true, "Only while an app uses one. Click it to see which"),
      sw("status.down", "Downloads", true, "Only while your browser downloads a file"),
      sw("status.locks", "Caps lock", true, "Only while it is on"),
      sw("status.sound", "Volume", false),
      sw("status.mic", "Microphone", false),
      sw("status.layout", "Keyboard layout", false),
      sw("status.net", "Network", true),
      sw("status.blue", "Bluetooth", true, "And the devices that are connected"),
      sw("status.power", "Battery", true, "Shows the power mode on a PC without one"),
      sw("status.bell", "Notifications", false) ] },
    { n: "Live island widget", rows: [
      sw("island.media", "Show the song", true),
      rg("island.wide", "Longest song title", 200, 60, 500, " px", "", { when: "island.media" }),
      sw("island.timer", "Show the focus timer", true),
      sw("island.flash", "Show volume, brightness and other changes", true) ] },
    { n: "Music visualiser", rows: [
      sw("bar.wave", "Show it on the bar", false, "Moves while music plays, and rests in game mode and fullscreen"),
      pk("bar.waveStyle", "Style", "bars", [["bars", "Bars"], ["mirror", "From the middle"], ["dots", "Dots"]], "", { when: "bar.wave" }),
      pk("bar.waveAt", "Where", "inside", [["inside", "In the bar"], ["outside", "Out of the bar"]], "", { when: "bar.wave" }),
      pk("bar.waveColor", "Colour", "accent", [["accent", "Accent"], ["second", "Secondary"], ["third", "Tertiary"], ["fg", "Text"]], "", { when: "bar.wave" }),
      rg("bar.waveForce", "Strength", 40, 10, 100, "%", "", { when: "bar.wave", step: 5 }),
      rg("bar.waveWidth", "Bar width", 5, 2, 16, " px", "", { when: "bar.wave" }),
      sw("bar.waveClear", "Keep clear of widgets", false, "Needs a bar with free space between its parts", { when: "bar.wave" }) ] },
    { n: "Your own widget", rows: [
      tx("bar.cmd", "Show the output of", "", "A command. Add the Command widget to the bar to see it"),
      tx("bar.cmdIcon", "Icon", "terminal", "A name from fonts.google.com/icons"),
      rg("bar.cmdEvery", "Refresh every", 30, 1, 600, " s"),
      tx("bar.cmdClick", "When clicked, run", "") ] } ] },
  { id: "dashboard", icon: "dashboard", n: "Dashboard", groups: [
    { n: "General", rows: [
      sw("dashboard.enabled", "Enabled", true),
      sw("dashboard.showOnHover", "Show on hover", true, "Reveal when the cursor reaches the screen edge"),
      sw("dashboard.showClockSeconds", "Show clock seconds", false, "Display seconds for the clock in the main panel") ] },
    { n: "Tabs", rows: [
      sw("dashboard.showDashboard", "Dashboard", true),
      sw("dashboard.showMedia", "Media", true),
      sw("dashboard.showPerformance", "Performance", true),
      sw("dashboard.showWeather", "Weather", true),
      sw("dashboard.showAi", "AI", true, "Chat with Claude Code or OpenCode") ] },
    { n: "Performance widgets", rows: [
      sw("dashboard.performance.showBattery", "Battery", true),
      sw("dashboard.performance.showGpu", "GPU", true),
      sw("dashboard.performance.showCpu", "CPU", true),
      sw("dashboard.performance.showMemory", "Memory", true),
      sw("dashboard.performance.showStorage", "Storage", true),
      sw("dashboard.performance.showNetwork", "Network", true) ] },
    { n: "Behaviour", rows: [
      rg("dashboard.dragThreshold", "Drag threshold", 50, 0, 200, "", "Pixels dragged before the dashboard opens", { step: 5, spin: true }) ] } ] },
  { id: "dock", icon: "dock_to_bottom", n: "Dock", hero: "dock", groups: [
    { n: "Dock", rows: [
      sw("dock.on", "Show the dock", true),
      pk("dock.edge", "Edge", "bottom", EDGES),
      rg("dock.size", "Icon size", 40, 24, 80, " px"),
      sw("dock.hide", "Hide automatically", true),
      sw("dock.running", "Show running apps", true),
      pk("dock.screens", "Show on", "main", SCREENS) ] } ] },
  { id: "notifications", icon: "notifications", n: "Notifications", groups: [
    { n: "Notifications", rows: [
      sw("notif.dnd", "Do not disturb", false, "Critical ones still appear, and apps you always show"),
      pk("notif.pos", "Appear at", "top-right", [["top-right", "Top right"], ["top-left", "Top left"], ["bottom-right", "Bottom right"], ["bottom-left", "Bottom left"]]),
      pk("notif.screen", "Show on", "focused", [["focused", "Screen in use"], ["main", "Main display"]]),
      rg("notif.time", "Stay for", 6, 2, 30, " s"),
      rg("notif.width", "Width", 380, 280, 600, " px", "", { step: 10 }),
      rg("notif.max", "At most", 4, 1, 10, " at once"),
      sw("notif.history", "Keep a history", true, "The last 80, only on this PC"),
      sw("notif.fullscreen", "Quiet in fullscreen", true) ] } ] },
  { id: "windows", icon: "select_window", n: "Windows", groups: [
    { n: "Tiling", rows: [
      pk("win.layout", "Layout", "dwindle", [["dwindle", "Dwindle"], ["master", "Master"], ["scrolling", "Scrolling"], ["monocle", "One at a time"]]),
      rg("win.gapIn", "Gap between windows", 5, 0, 40, " px"),
      rg("win.gapOut", "Gap from edges", 10, 0, 60, " px") ] },
    { n: "Look", rows: [
      rg("win.border", "Border", 2, 0, 10, " px"),
      rg("win.radius", "Rounding", 16, 0, 40, " px"),
      rg("win.power", "Corner shape", 2.4, 1, 6, "", "2 is a circle, 4 is a squircle", { step: 0.1 }),
      rg("win.inactive", "Inactive opacity", 100, 40, 100, "%"),
      sw("win.dim", "Dim inactive windows", false),
      sw("win.shadow", "Shadows", true),
      sw("win.blur", "Blur", true),
      rg("win.blurSize", "Blur strength", 6, 1, 20, "", "", { when: "win.blur" }) ] },
    { n: "Animation", rows: [
      pk("win.anim", "Style", "spring", [["spring", "Springy"], ["smooth", "Smooth"], ["snappy", "Snappy"], ["off", "Off"]]),
      pk("win.spaces", "Workspaces", "slide", [["slide", "Slide"], ["slidevert", "Slide vertically"], ["fade", "Fade"]]) ] } ] },
  { id: "power", icon: "bolt", n: "Power", hero: "power", groups: [
    { n: "When idle", rows: [
      pk("idle.lock", "Lock after", 15, [[0, "Never"], [5, "5 minutes"], [10, "10 minutes"], [15, "15 minutes"], [30, "30 minutes"], [60, "1 hour"]]),
      pk("idle.screen", "Turn off screens after", 20, [[0, "Never"], [5, "5 minutes"], [10, "10 minutes"], [20, "20 minutes"], [30, "30 minutes"], [60, "1 hour"]]),
      pk("idle.sleep", "Sleep after", 0, [[0, "Never"], [30, "30 minutes"], [60, "1 hour"], [120, "2 hours"]]) ] } ] },
  { id: "launcher", icon: "grid_view", n: "App launcher", groups: [
    { n: "Hero image", rows: [
      pk("launcher.hero", "Hero image", "", [["", "Off"], ["wallpaper", "Wallpaper"], ["custom", "A picture of your own"]], "A banner at the top of the launcher"),
      tx("launcher.heroImage", "Picture", "", "A picture on this PC. Choose one with the button above", { when: "launcher.hero=custom" }),
      rg("launcher.heroHeight", "Height", 120, 60, 240, " px", "", { step: 10, when: "launcher.hero" }) ] },
    { n: "Apps", rows: [
      sw("launcher.tap", "Open with the Super key", true, "Tap Super by itself. Shortcuts that use it still work"),
      pk("launcher.style", "Style", "grid", [["grid", "Grid"], ["list", "List"]], "A grid of icons, or a list with names and descriptions"),
      rg("launcher.columns", "Columns", 6, 4, 9, "", "", { when: "launcher.style=grid" }),
      rg("launcher.width", "Width", 760, 520, 1200, " px", "", { step: 20, when: "launcher.style=list" }),
      rg("launcher.rows", "Rows", 4, 2, 7),
      rg("launcher.size", "Icon size", 48, 32, 80, " px", "", { step: 4 }),
      sw("launcher.names", "Show app names", true, "Off keeps only the icons", { when: "launcher.style=grid" }),
      pk("launcher.sort", "Order", "used", [["used", "Most used"], ["az", "A to Z"], ["za", "Z to A"]]),
      sw("launcher.dockFirst", "Dock apps first", false, "Keep the apps pinned to the dock at the start"),
      sw("launcher.groups", "Category chips", true, "Games, internet, code and the other groups above the apps") ] },
    { n: "Search", rows: [
      sw("launcher.calc", "Calculator", true, "Type a sum to copy its result"),
      sw("launcher.windows", "Open windows", true, "Find windows by title or app"),
      sw("launcher.actions", "Shell actions", true, "Panels, capture and the other shortcuts"),
      sw("launcher.settings", "Settings", true, "Jump to a page or a setting"),
      sw("launcher.web", "Search the web", true, "When nothing else matches"),
      pk("launcher.engine", "Search with", "ddg", [["ddg", "DuckDuckGo"], ["google", "Google"], ["brave", "Brave"], ["startpage", "Startpage"], ["wikipedia", "Wikipedia"]], "", { when: "launcher.web" }) ] },
    { n: "Tools", rows: [
      sw("launcher.clipboard", "Clipboard history", true, "The ; shortcut and its button"),
      sw("launcher.emoji", "Emoji picker", true, "The : shortcut and its button"),
      sw("launcher.paste", "Paste what you pick", true, "From the clipboard history and the emoji, into the window you were in. Shift + Enter only copies", { when: "launcher.clipboard|launcher.emoji" }),
      sw("launcher.translate", "Translate", true, "The @ shortcut and its button"),
      sw("launcher.files", "File search", true, "Start with / to find files in your home folder") ] },
    { n: "Results", rows: [
      sw("launcher.preview", "Show the chosen result up close", true, "With the app's own shortcuts, or the whole text you copied") ] } ] },
  { id: "apps", icon: "apps", n: "Default apps", groups: [
    { n: "Open with", rows: [
      pk("apps.browser", "Browser", "", "browsers"),
      pk("apps.files", "Files", "", "files"),
      pk("apps.editor", "Text editor", "", "editors"),
      tx("apps.terminal", "Terminal", "kitty", "The command that opens it") ] },
    { n: "At login", rows: [
      tx("apps.startup", "Also start", "", "Commands separated by ;") ] },
    { n: "System updates", rows: [
      sw("updates.on", "Look for updates", true, "Arch, the AUR and Akari itself. The bar shows how many are waiting"),
      sw("updates.always", "Always show the icon", true, "Off hides it from the bar while nothing is waiting", { when: "updates.on" }),
      rg("updates.every", "Every", 3, 1, 24, " h", "", { when: "updates.on" }),
      tx("updates.cmd", "Update with", "", "Empty uses arch-update, yay, paru or pacman") ] } ] },
  { id: "capture", icon: "screenshot_region", n: "Capture", groups: [
    { n: "Screenshots", rows: [
      sw("shot.on", "Show a preview", true, "A small picture to edit, copy, drag into an app or throw away"),
      rg("shot.time", "Stay for", 6, 2, 30, " s", "It waits while you point at it", { when: "shot.on" }),
      pk("shot.pos", "Appear at", "bottom-left", [["top-left", "Top left"], ["top-right", "Top right"], ["bottom-left", "Bottom left"], ["bottom-right", "Bottom right"]], "", { when: "shot.on" }) ] },
    { n: "Screen recording", rows: [
      tx("record.dir", "Folder", "~/Videos/Recordings"),
      pk("record.fps", "Frame rate", 60, [[30, "30"], [60, "60"], [120, "120"], [144, "144"]]),
      pk("record.sound", "Record sound from", "output", [["output", "The PC"], ["both", "PC and mic"], ["none", "Nothing"]]) ] },
    { n: "Text from the screen", rows: [
      tx("record.lang", "Language", "eng", "Tesseract codes, for example ita+eng") ] } ] },
  { id: "assistant", icon: "auto_awesome", n: "Assistant", groups: [
    { n: "Coding agent", rows: [
      pk("ai.agent", "Ask", "auto", [["auto", "Whichever is installed"], ["claude", "Claude Code"], ["opencode", "OpenCode"]], "For themes, looks and changes to the shell") ] },
    { n: "Chat", rows: [
      pk("ai.chat", "Talk to", "auto", [["auto", "Whichever is installed"], ["claude", "Claude Code"], ["opencode", "OpenCode"], ["server", "A model server"]], "You can also switch in the chat"),
      pk("ai.may", "Claude Code and OpenCode may", "akari", [["akari", "Change this desktop"], ["talk", "Only talk"]], "In the chat. With the first they can use the akari command and write themes, bars and looks"),
      pk("ai.usage", "Usage on the bar shows", "top", [["top", "The limit you are closest to"], ["short", "The last 5 hours"], ["week", "This week"]], "Add the AI usage widget to the bar to see it. Point at it for all of them"),
      tx("ai.url", "Server", "http://localhost:11434/v1", "Anything that speaks the OpenAI format. This one is Ollama on this PC"),
      tx("ai.model", "Model", "llama3.2", "A key, if the server needs one, goes in ~/.config/akari/ai.key") ] },
    { n: "Translate", rows: [ tx("translate.to", "Translate to", "en", "Two letters. Type @ in the search to translate") ] } ] },
  { id: "weather", icon: "partly_cloudy_day", n: "Weather", groups: [
    { n: "Weather", rows: [
      sw("weather.on", "Show the weather", true, "From open-meteo.com"),
      tx("weather.place", "Place", "", "Empty uses your time zone's city"),
      pk("weather.unit", "Units", "c", [["c", "°C, km/h"], ["f", "°F, mph"]]) ] } ] },
  { id: "date", icon: "schedule", n: "Date and time", groups: [
    { n: "Focus timer", rows: [
      rg("focus.work", "Focus for", 25, 5, 90, " min", "The timer is in the sidebar", { step: 5 }),
      rg("focus.rest", "Break for", 5, 1, 30, " min") ] },
    { n: "Clock", rows: [
      sw("date.ntp", "Set automatically", true, "Asks for your password"),
      pk("date.zone", "Time zone", "", "zones", "Asks for your password"),
      pk("date.first", "Week starts on", 1, [[1, "Monday"], [0, "Sunday"], [6, "Saturday"]]) ] } ] },
  { id: "about", icon: "info", n: "About", hero: "about", groups: [] }
]

// Settings that have their own editors instead of a row.
var EXTRA = {
  "bar.style": "frame", "bar.edge": "left", "bar.shape": "full", "bar.form": {}, "ai.models": {}, "ai.efforts": {},
  "bar.start": ["launcher", "workspaces"], "bar.center": ["title"], "bar.end": ["updates", "shelf", "tray", "clock", "status", "session"],
  "look.preset": "frame", "days": {}, "used": {}, "shelf": [], "sound.together": false, "sound.outs": [], "sound.before": "", "sound.all": [1, false], "eq.on": false, "eq.bands": [0, 0, 0, 0, 0, 0, 0, 0, 0, 0],
  "tray.hiddenIcons": [], "tray.iconSubs": [],
  "desk.items": [{ id: 1, t: "clock", x: 0.04, y: 0.06, s: 1 }], "saved": {}, "extra": {}, "lent": {}, "todo": [], "notes": "", "dash": "today",
  "theme.source": "wallpaper", "wall.path": "", "wall.each": {}, "wall.part": "", "pointer.theme": "",
  "displays.main": "", "displays.each": {}, "notif.apps": {}, "win.rules": [],
  "gamebar": { "pinned": [], "at": {} }, "reminders": [],
  "dock.pinned": ["firefox", "kitty", "thunar", "steam"], "launcher.hidden": [],
  // isleap's own binds. Workspaces 1 to 0, mouse and media keys are in hypr/modules.
  "keys": [
    { k: "SUPER + T", a: "terminal" }, { k: "SUPER + Q", a: "close" },
    { k: "SUPER + B", a: "custom", c: "google-chrome-stable" }, { k: "SUPER + C", a: "custom", c: "code" },
    { k: "SUPER + P", a: "session" }, { k: "SUPER + E", a: "files" },
    { k: "SUPER + SPACE", a: "launcher" }, { k: "SUPER + A", a: "dashboard" }, { k: "SUPER + X", a: "controls" },
    { k: "SUPER + TAB", a: "overview" }, { k: "SUPER + R", a: "reload" },
    { k: "SUPER + D", a: "chatSpace" }, { k: "SUPER + M", a: "musicSpace" },
    { k: "SUPER + W", a: "float" }, { k: "SUPER + F", a: "maximize" }, { k: "SUPER + SHIFT + F", a: "fullscreen" },
    { k: "SUPER + J", a: "focusLeft" }, { k: "SUPER + L", a: "focusRight" }, { k: "SUPER + I", a: "focusUp" }, { k: "SUPER + K", a: "focusDown" },
    { k: "SUPER + S", a: "scratch" }, { k: "SUPER + N", a: "controls" },
    { k: "SUPER + V", a: "clipboard" }, { k: "SUPER + SHIFT + C", a: "clipboard" }, { k: "SUPER + SHIFT + S", a: "shotArea" }, { k: "SUPER + SHIFT + V", a: "capture" },
    { k: "SUPER + SHIFT + W", a: "wallpapers" }, { k: "SUPER + SHIFT + T", a: "themes" }, { k: "SUPER + ALT + SPACE", a: "controls" },
    { k: "SUPER + SHIFT + L", a: "lock" }, { k: "SUPER + SHIFT + P", a: "colorPick" },
    { k: "SUPER + PERIOD", a: "emoji" }, { k: "SUPER + COMMA", a: "settings" },
    { k: "SUPER + G", a: "gamebar" }, { k: "SUPER + SLASH", a: "cheatsheet" }, { k: "SUPER + SHIFT + A", a: "assistant" },
    { k: "SUPER + SHIFT + M", a: "lyrics" }, { k: "CTRL + SHIFT + ESCAPE", a: "performance" }, { k: "SUPER + SHIFT + D", a: "shelf" },
    { k: "SUPER + SHIFT + R", a: "record" }, { k: "SUPER + ALT + R", a: "recordArea" },
    { k: "SUPER + SHIFT + X", a: "shotText" }, { k: "SUPER + SHIFT + Q", a: "shotCode" },
    { k: "PRINT", a: "shotScreen" }, { k: "SUPER + ALT + S", a: "shotWindow" },
    { k: "SUPER + ALT + W", a: "nextWall" }, { k: "SUPER + ALT + D", a: "arrange" }, { k: "SUPER + ALT + M", a: "mirror" },
    { k: "SUPER + SHIFT + SPACE", a: "custom", c: "qs -c akari ipc call shell launch translate" }
  ]
}

// One-click layouts for Settings > Bar. Whatever you had before is kept as "Before".
var PRESETS = {
  frame: ["Frame", { "bar.style": "frame", "bar.edge": "left", "bar.size": 60, "bar.radius": 25, "bar.start": ["launcher", "workspaces"], "bar.center": ["title"], "bar.end": ["updates", "shelf", "tray", "clock", "status", "session"], "bar.spaces": "shapes", "bar.minSpaces": 5, "bar.date": "", "bar.controls": "sidebar" }],
  // The frame's other shapes (`bar.shape`): thin, with bulges around the widgets.
  tabs: ["Tabs", {"bar.style": "frame", "bar.shape": "tabs", "bar.edge": "top", "bar.size": 46, "bar.radius": 22, "bar.start": ["launcher", "workspaces"], "bar.center": ["island"], "bar.end": ["updates", "tray", "status", "session"], "bar.spaces": "dots", "bar.minSpaces": 4, "bar.date": "", "bar.controls": "sidebar"}],
  ends: ["Ends", {"bar.style": "frame", "bar.shape": "ends", "bar.edge": "top", "bar.size": 46, "bar.radius": 22, "bar.start": ["launcher", "workspaces"], "bar.center": ["island"], "bar.end": ["updates", "tray", "status", "session"], "bar.spaces": "dots", "bar.minSpaces": 4, "bar.date": "", "bar.controls": "sidebar"}],
  notch: ["Notch", {"bar.style": "frame", "bar.shape": "notch", "bar.edge": "top", "bar.size": 46, "bar.radius": 22, "bar.start": ["launcher", "workspaces"], "bar.center": ["island"], "bar.end": ["updates", "tray", "status", "session"], "bar.spaces": "dots", "bar.minSpaces": 4, "bar.date": "", "bar.controls": "sidebar", "bar.space": 20}],
  // The same bulges, floating.
  island: ["Island", { "bar.style": "island", "bar.edge": "top", "bar.size": 48, "bar.radius": 24, "bar.start": ["launcher", "workspaces"], "bar.center": ["island"], "bar.end": ["updates", "tray", "status", "session"], "bar.spaces": "dots", "bar.minSpaces": 4, "bar.date": "ddd d", "bar.controls": "sidebar" }],
  pills: ["Pills", {"bar.style": "island", "bar.edge": "top", "bar.size": 46, "bar.radius": 23, "bar.gap": 8, "bar.start": ["launcher", "workspaces"], "bar.center": ["island"], "bar.end": ["updates", "tray", "status", "session"], "bar.spaces": "dots", "bar.minSpaces": 4, "bar.date": "", "bar.controls": "sidebar", "bar.shape": "tabs"}],
  // These have a form (see Bars.qml): pieces drawn in place of the plain bar. Settings lists them with the generated bars.
  blades: ["Neon Blades", {"bar.style": "island", "bar.edge": "top", "bar.size": 46, "bar.radius": 6, "bar.gap": 8, "bar.length": 70, "bar.space": 0, "bar.place": "center", "bar.compact": false, "bar.start": ["launcher", "workspaces"], "bar.center": ["island"], "bar.end": ["updates", "tray", "status", "session"], "bar.spaces": "dots", "bar.minSpaces": 4, "bar.date": "", "bar.controls": "sidebar", "bar.form": {"pieces": [{"on": "start", "slant": 14, "grow": [14, 14], "radius": 4, "fill": "primaryC"}, {"on": "center", "slant": 14, "grow": [14, 14], "radius": 4}, {"on": "end", "slant": 14, "grow": [14, 14], "radius": 4, "fill": "secondC"}], "line": {"color": "accent", "width": 2}, "glow": "accent"}}],
  beads: ["Beads", {"bar.style": "island", "bar.edge": "top", "bar.size": 46, "bar.radius": 23, "bar.gap": 8, "bar.length": 90, "bar.space": 0, "bar.place": "center", "bar.compact": false, "bar.start": ["launcher", "workspaces"], "bar.center": ["island"], "bar.end": ["updates", "tray", "status", "session"], "bar.spaces": "dots", "bar.minSpaces": 4, "bar.date": "", "bar.controls": "sidebar", "bar.form": {"pieces": [{"cross": [0.44, 0.56], "radius": 3, "fill": "ctl"}, {"on": "start", "grow": [4, 4], "fill": "card"}, {"on": "center", "grow": [4, 4], "fill": "card"}, {"on": "end", "grow": [4, 4], "fill": "card"}], "melt": 14}}],
  ticket: ["Ticket", {"bar.style": "island", "bar.edge": "top", "bar.size": 46, "bar.radius": 16, "bar.gap": 8, "bar.length": 0, "bar.space": 40, "bar.place": "center", "bar.compact": false, "bar.start": ["launcher", "workspaces"], "bar.center": ["island"], "bar.end": ["updates", "tray", "status", "session"], "bar.spaces": "dots", "bar.minSpaces": 4, "bar.date": "", "bar.controls": "sidebar", "bar.form": {"pieces": [{"grow": [16, 16], "radius": 14, "corner": "scoop", "fill": "primaryC", "fade": "thirdC"}], "line": {"color": "accent", "width": 1.5}}}],
  cockpit: ["Cockpit", {"bar.style": "island", "bar.edge": "bottom", "bar.size": 46, "bar.radius": 23, "bar.gap": 0, "bar.length": 0, "bar.space": 20, "bar.place": "start", "bar.compact": false, "bar.start": ["launcher", "workspaces"], "bar.center": ["island"], "bar.end": ["updates", "tray", "status", "session"], "bar.spaces": "dots", "bar.minSpaces": 4, "bar.date": "", "bar.controls": "sidebar", "bar.form": {"pieces": [{"edge": true, "corner": "cut", "radius": 16, "grow": [14, 14]}, {"on": "center", "cross": [0.88, 1.2], "radius": 6, "grow": [-60, -60], "cut": true}], "line": {"color": "third", "width": 2}}}]
}
var BAR_LOOKS = ["frame", "tabs", "ends", "notch", "island", "pills"]      // the ones without a form
var BAR_STYLES = [["frame", "Frame"], ["island", "Island"]]
var MODULES = [["launcher", "Launcher", "grid_view"], ["workspaces", "Workspaces", "view_carousel"], ["apps", "Apps", "apps"],
  ["title", "Window title", "title"], ["clock", "Clock", "schedule"], ["weather", "Weather", "partly_cloudy_day"], ["updates", "Updates", "deployed_code_update"], ["command", "Command", "terminal"], ["island", "Live island", "blur_on"], ["shelf", "File shelf", "inventory_2"], ["mirror", "Mirror", "photo_camera_front"], ["ai", "Assistant", "auto_awesome"], ["usage", "AI usage", "data_usage"], ["media", "Media", "music_note"], ["stats", "System load", "memory"], ["utils", "Quick tools", "construction"],
  ["tray", "System tray", "widgets"], ["status", "Status", "tune"], ["settings", "Settings", "settings"], ["session", "Power", "power_settings_new"]]

// Shortcut actions. ipc = tell the shell, lua = a Hyprland dispatcher, app = one of the default apps.
// Spaces that slide in over your windows, each for one app: the window classes that live there, in lower case, and what starts it.
var SPACES = {
  chat: [["discord", "vesktop", "equibop"], "for a in discord vesktop equibop; do command -v $a >/dev/null && exec $a; done; notify-send -a Akari 'Get Discord in Akari Hello to use its space'"],
  music: [["spotify"], "command -v spotify >/dev/null && exec spotify; notify-send -a Akari 'Get Spotify in Akari Hello to use its space'"]
}
// Through Shots.qml, and straight to hyprshot while the shell isn't running.
function shot(what, mode) { return "qs -c akari ipc call shell shot " + what + " || hyprshot -m " + mode + " --output-folder ~/Pictures/Screenshots" }
var ACTIONS = [
  { a: "launcher", n: "Open launcher", ipc: "panel launcher" }, { a: "controls", n: "Open quick settings", ipc: "panel controls" },
  { a: "dashboard", n: "Open dashboard", ipc: "panel dashboard" }, { a: "media", n: "Open media", ipc: "panel media" },
  { a: "overview", n: "Workspace overview", ipc: "panel overview" }, { a: "capture", n: "Capture menu", ipc: "panel capture" },
  { a: "gamebar", n: "Game bar", ipc: "gamebar" },
  { a: "cheatsheet", n: "Show all keybinds", ipc: "panel keys" }, { a: "performance", n: "Open performance", ipc: "dash perf" }, { a: "lyrics", n: "Open lyrics", ipc: "dash media" },
  { a: "assistant", n: "Open assistant", ipc: "panel ai" }, { a: "aiPage", n: "Make a theme with AI", ipc: "page ai" }, { a: "mirror", n: "Open mirror", ipc: "panel mirror" }, { a: "shelf", n: "Open file shelf", ipc: "panel shelf" }, { a: "arrange", n: "Arrange desktop widgets", ipc: "arrange" },
  { a: "record", n: "Record the screen", ipc: "record screen" }, { a: "recordArea", n: "Record an area", ipc: "record area" },
  { a: "brightUp", n: "Brightness up", ipc: "brightness 5" }, { a: "brightDown", n: "Brightness down", ipc: "brightness -5" },
  { a: "clipboard", n: "Clipboard history", ipc: "launch clipboard" }, { a: "emoji", n: "Emoji picker", ipc: "launch emoji" },
  { a: "settings", n: "Open settings", ipc: "settings" }, { a: "hello", n: "Open Akari Hello", ipc: "hello welcome" }, { a: "wallpapers", n: "Wallpaper switcher", ipc: "panel wallpapers" }, { a: "themes", n: "Choose theme", ipc: "page appearance" },
  { a: "session", n: "Power menu", ipc: "panel session" }, { a: "lock", n: "Lock", ipc: "lock" },
  { a: "nextWall", n: "Next wallpaper", ipc: "nextWallpaper" }, { a: "barStyle", n: "Next bar shape", ipc: "nextBarStyle" },
  { a: "reload", n: "Restart the shell", cmd: "qs -c akari kill; qs -c akari" },
  { a: "terminal", n: "Terminal", app: "terminal" }, { a: "files", n: "Files", app: "files" }, { a: "browser", n: "Browser", app: "browser" },
  { a: "close", n: "Close window", lua: "hl.dsp.window.close()" },
  { a: "maximize", n: "Maximise", lua: "hl.dsp.window.fullscreen({ mode = \"maximized\", action = \"toggle\" })" },
  { a: "fullscreen", n: "Fullscreen", lua: "hl.dsp.window.fullscreen({ mode = \"fullscreen\", action = \"toggle\" })" },
  { a: "float", n: "Float window", lua: "hl.dsp.window.float({ action = \"toggle\" })" },
  { a: "pin", n: "Pin window", lua: "hl.dsp.window.pin()" },
  { a: "focusLeft", n: "Focus left", lua: "hl.dsp.focus({ direction = \"left\" })" }, { a: "focusRight", n: "Focus right", lua: "hl.dsp.focus({ direction = \"right\" })" },
  { a: "focusUp", n: "Focus up", lua: "hl.dsp.focus({ direction = \"up\" })" }, { a: "focusDown", n: "Focus down", lua: "hl.dsp.focus({ direction = \"down\" })" },
  { a: "scratch", n: "Scratchpad", lua: "hl.dsp.workspace.toggle_special(\"magic\")" },
  { a: "chatSpace", n: "Discord space", space: "chat" }, { a: "musicSpace", n: "Spotify space", space: "music" },
  { a: "shotArea", n: "Screenshot an area", cmd: shot("area", "region") },
  { a: "shotWindow", n: "Screenshot a window", cmd: shot("window", "window") },
  { a: "shotScreen", n: "Screenshot a screen", cmd: shot("screen", "output") },
  { a: "shotText", n: "Copy text from the screen", ipc: "grab text" }, { a: "shotCode", n: "Read a QR code", ipc: "grab code" },
  { a: "dictate", n: "Dictate", lua: "hl.dsp.global(\"akari:dictate\")" },
  { a: "colorPick", n: "Pick a colour", cmd: "hyprpicker -a" },
  { a: "custom", n: "Run a command" }
]
var LAYOUTS = [["us", "English (US)"], ["gb", "English (UK)"], ["it", "Italian"], ["de", "German"], ["fr", "French"], ["es", "Spanish"], ["pt", "Portuguese"], ["br", "Portuguese (Brazil)"], ["ch", "Swiss"], ["pl", "Polish"], ["cz", "Czech"], ["se", "Swedish"], ["no", "Norwegian"], ["dk", "Danish"], ["fi", "Finnish"], ["nl", "Dutch"], ["tr", "Turkish"], ["gr", "Greek"], ["ru", "Russian"], ["ua", "Ukrainian"], ["jp", "Japanese"], ["kr", "Korean"]]

// id: [name, dark?, background, card, control, outline, text, quiet text, accent, warning, danger]
var THEMES = {
  eink: ["E-Ink", true, "#1a1a1a", "#242424", "#2e2e2e", "#707070", "#e8e8e8", "#a8a8a8", "#e8e8e8", "#e08a5a", "#f07070"],
  mocha: ["Mocha", true, "#1e1e2e", "#292a3d", "#3a3c50", "#7f849c", "#cdd6f4", "#a6adc8", "#cba6f7", "#fab387", "#f38ba8"],
  tokyo: ["Tokyo", true, "#1a1b26", "#232533", "#2f3549", "#6b75a0", "#c0caf5", "#9aa5ce", "#7aa2f7", "#ff9e64", "#f7768e"],
  gruvbox: ["Gruvbox", true, "#282828", "#32302f", "#504945", "#928374", "#ebdbb2", "#bdae93", "#fabd2f", "#fe8019", "#fb6a55"],
  rose: ["Rosé", true, "#232136", "#2a273f", "#393552", "#817c9c", "#e0def4", "#aba7c4", "#c4a7e7", "#f6c177", "#eb6f92"],
  carbon: ["Carbon", true, "#161616", "#202020", "#303030", "#7a7a7a", "#f2f4f8", "#a8a8a8", "#ff7eb6", "#fddc69", "#ff8389"],
  latte: ["Latte", false, "#eff1f5", "#e2e5ec", "#ccd0da", "#7c7f93", "#3c3f58", "#585b72", "#7a30d8", "#b34700", "#c00d35"]
}

function defaults() {
  var out = {}
  function put(k, v) {
    var p = k.split("."), o = out
    for (var i = 0; i < p.length - 1; i++) o = o[p[i]] = o[p[i]] || {}
    o[p[p.length - 1]] = JSON.parse(JSON.stringify(v))
  }
  for (var k in EXTRA) put(k, EXTRA[k])
  PAGES.forEach(function (p) { p.groups.forEach(function (g) { g.rows.forEach(function (r) { put(r.k, r.d) }) }) })
  return out
}
