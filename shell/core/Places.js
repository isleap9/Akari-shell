.pragma library
.import "Schema.js" as Schema
// Where everything sits in the settings window. Schema.js says what the settings are; this says which page shows them.
//
// PAGES: id, n: name, s: description, icon, and for pages in the side list a cat (cards of one category sit together).
// A page with `up` is a sub-page of that page. Its body is a list of blocks:
//   { hero, n, finds }      a custom block (SetParts.qml). finds = what search should know about it: [name, hint]
//   { from, g, n, keys }    a group of Schema.js rows: page and group name, n renames it, keys picks some of them
//   { links, n }            rows that open sub-pages
// join: true glues a group to the block above it
var PAGES = [
  { id: "style", cat: "appearance", icon: "palette", n: "Wallpaper & style", s: "Wallpaper, colours, fonts, widgets", body: [
    { hero: "preview" },
    { links: ["fonts", "looks", "desktop"] },
    { from: "appearance", g: "Surfaces" }, { from: "appearance", g: "Icons" }, { from: "appearance", g: "Motion" } ] },
  { id: "wallpapers", up: "style", icon: "wallpaper", n: "Wallpapers", s: "Pictures, videos, how they change", body: [
    { hero: "wallpaper", finds: [["Choose a wallpaper", "Pictures and videos from your folder"], ["Random wallpaper", ""], ["Search Wallhaven", "Find wallpapers on wallhaven.cc and save them to your folder"], ["Wallhaven filters", "Categories, purity, resolution, colour and sorting"]] }, { from: "wallpaper", g: "Wallpaper", n: "Behaviour" }, { from: "wallpaper", g: "Movement" } ] },
  { id: "colours", up: "style", icon: "colors", n: "Colours", s: "Theme, light or dark, your accent", body: [
    { hero: "themes", finds: [["Theme", "E-Ink, Mocha, Tokyo, Gruvbox, Rosé, Carbon, Latte, accent or from the wallpaper"]] }, { from: "appearance", g: "Colour" } ] },
  { id: "fonts", up: "style", icon: "text_fields", n: "Fonts", s: "Families, sizes, smoothing", body: [
    { hero: "fonts" }, { from: "fonts", g: "Families" }, { from: "fonts", g: "Size" }, { from: "fonts", g: "Rendering" } ] },
  { id: "looks", up: "style", icon: "style", n: "Saved looks", s: "Keep, share and switch whole looks", body: [
    { hero: "looks", finds: [["Save the look you have now", "Shape, colours, fonts, widgets and windows"], ["Open the looks folder", "To share or add looks"]] } ] },
  { id: "desktop", up: "style", icon: "widgets", n: "Desktop widgets", s: "Clock, weather and more on the wallpaper", body: [
    { hero: "desktop", finds: [["Arrange widgets", "Or right click the wallpaper"], ["Add a widget", "Clock, weather, music, system, calendar, to do, notes, visualiser with lyrics, picture"]] }, { from: "desktop", g: "Widgets" }, { from: "desktop", g: "Clock" },
    { from: "desktop", g: "Behind the picture" }, { hero: "depth" } ] },

  { id: "network", cat: "connectivity", icon: "wifi", n: "Network", s: "Wi-Fi, ethernet", body: [
    { hero: "network", finds: [["Wi-Fi", "Turn it on, join and forget networks"], ["Wired", "Ethernet"], ["Advanced connections", "VPN, fixed addresses and more"]] } ] },
  { id: "bluetooth", cat: "connectivity", icon: "devices_other", noFill: true, n: "Connected devices", s: "Bluetooth, pairing", body: [
    { hero: "bluetooth", finds: [["Bluetooth", "Pair, connect and forget devices"], ["Discoverable", "Let nearby devices find this PC"], ["Look for new devices", "Pair something new"]] } ] },
  { id: "sound", cat: "connectivity", icon: "volume_up", n: "Audio", s: "App volumes, sound devices", body: [
    { hero: "sound", finds: [["Output", "Volume and speakers"], ["Several outputs at once", "Speakers and a headset together"], ["Input", "Level and microphones"]] }, { links: ["mixer", "dictation"] },
    { from: "sound", g: "Behaviour" }, { from: "sound", g: "Media" }, { hero: "equaliser", n: "Equaliser", finds: [["Equaliser", "Ten bands, through EasyEffects"]] } ] },
  { id: "mixer", up: "sound", icon: "tune", n: "App volumes", s: "Each app on its own", body: [{ hero: "mixer" }] },
  { id: "dictation", up: "sound", icon: "speech_to_text", n: "Dictation", s: "Talk, and it is typed for you", body: [
    { hero: "dictation", finds: [["Dictation", "Speech to text, on this PC only"], ["Dictation shortcut", "Hold it and talk"], ["Speech model", "Download or remove it"]] }, { from: "dictation", g: "Behaviour" } ] },
  { id: "displays", cat: "connectivity", icon: "monitor", n: "Displays", s: "Layout, resolution, night light", body: [
    { hero: "displays", finds: [["Resolution", "For each screen"], ["Refresh rate", "For each screen"], ["Scale", "For each screen"], ["Rotation", "For each screen"], ["Main display", "Shows the dock and volume level"], ["Arrange screens", "Drag them to match your desk"]] },
    { from: "displays", g: "All displays" }, { from: "displays", g: "Night light" } ] },
  { id: "input", cat: "connectivity", icon: "keyboard", n: "Input", s: "Mouse, touchpad, keyboard, shortcuts", body: [{ links: ["pointer", "keyboard", "keybinds"] }] },
  { id: "pointer", up: "input", icon: "mouse", n: "Mouse and pointer", s: "Speed, scrolling, touchpad, pointer theme", body: [
    { hero: "pointer", n: "Pointer", finds: [["Pointer theme", "How the pointer looks"]] }, { from: "pointer", g: "Pointer", n: "", join: true }, { from: "pointer", g: "Mouse" }, { from: "pointer", g: "Touchpad" } ] },
  { id: "keyboard", up: "input", icon: "keyboard", n: "Keyboard", s: "Layouts, repeat, Num Lock", body: [{ from: "keyboard", g: "Layout" }, { from: "keyboard", g: "Typing" }] },
  { id: "keybinds", up: "input", icon: "keyboard_command_key", n: "Keybinds", s: "Your shortcuts", body: [{ hero: "keybinds", finds: [["Shortcuts", "Add, change and remove them"]] }] },

  { id: "power", cat: "system", icon: "bolt", n: "Power", s: "Power mode, screen and sleep timers", body: [
    { hero: "power", finds: [["Power mode", "Saver, balanced or performance"]] }, { from: "power", g: "When idle" } ] },
  { id: "lock", cat: "system", icon: "lock", n: "Lock and login", s: "Lock screen, login screen", body: [
    { from: "lock", g: "Lock screen" }, { hero: "login", n: "Login screen", finds: [["Login screen", "SDDM, with a preview"]] }, { from: "login", g: "Look", n: "", join: true } ] },
  { id: "updates", cat: "system", icon: "update", n: "Updates", s: "System updates", body: [
    { hero: "updates", finds: [["Install updates", "What is waiting, from Arch, the AUR and Akari"], ["Check now", "Look for updates"]] }, { from: "apps", g: "System updates", n: "Behaviour" } ] },

  { id: "panels", cat: "shell", icon: "dock_to_bottom", n: "Panels", s: "Dashboard, bar, dock, launcher, hot corners", body: [{ links: ["dashboard", "bar", "dock", "launcher", "corners"] }] },
  { id: "dashboard", up: "panels", icon: "dashboard", n: "Dashboard", s: "Tabs, widgets, opening", body: [
    { from: "dashboard", g: "General" }, { from: "dashboard", g: "Tabs" },
    { from: "dashboard", g: "Performance widgets" }, { from: "dashboard", g: "Behaviour" } ] },
  { id: "bar", up: "panels", icon: "toolbar", n: "Bar", s: "Look, edge, widgets", body: [
    { hero: "barLook", finds: [["Bar look", "Frame, Tabs, Ends, Notch, Island or Pills"], ["Position", "Which side of the screen the bar is on"]] },
    { from: "bar", g: "Widget style" },
    { n: "Widget settings", links: ["barTray", "barStatus", "barClock", "barSpaces", "barLauncher", "barTitle", "barIsland", "barUpdates", "barPower", "barCommand"] },
    { n: "The bar itself", links: ["barShape", "barOpening", "barWave", "barMade"] },
    { from: "bar", g: "Bar", n: "When and where it shows" },
    { hero: "barWidgets", n: "Arrange widgets", finds: [["Bar widgets", "Drag them between the three parts, click one for its settings"]] } ] },
  { id: "barShape", up: "bar", icon: "rounded_corner", n: "Size and shape", s: "Thickness, roundness, spacing", body: [{ from: "bar", g: "Size and shape", n: "" }] },
  { id: "barOwn", up: "bar", icon: "tune", n: "Only for this look", s: "Gap, length, place, shrinking", body: [{ from: "bar", g: "Only for this look", n: "" }] },
  { id: "barOpening", up: "bar", icon: "web_traffic", n: "Opening panels", s: "Pointing, quick settings, notifications, files", body: [
    { from: "bar", g: "Pointing", n: "" }, { from: "bar", g: "Opens when you point at" }, { from: "bar", g: "What the bar shows" }, { from: "bar", g: "Advanced" } ] },
  { id: "barWave", up: "bar", icon: "graphic_eq", n: "Music visualiser", s: "Style, place, colour", body: [{ from: "bar", g: "Music visualiser", n: "" }] },
  { id: "barMade", up: "bar", icon: "auto_awesome", n: "Generated bars", s: "Describe a bar and AI draws it", body: [
    { hero: "bars", finds: [["Generated bar", "Made with Claude Code or OpenCode"]] },
    { hero: "barDrawn", n: "Ready-made", finds: [["Ready-made bar", "Neon Blades, Beads, Ticket or Cockpit"]] } ] },
  // Settings of one widget: listed on the Bar page, and a click on it in the widget board opens them too (WIDGETS).
  { id: "barLauncher", up: "bar", icon: "grid_view", n: "App launcher", s: "Icon, colour", body: [{ from: "bar", g: "App launcher", n: "" }] },
  { id: "barSpaces", up: "bar", icon: "workspaces", n: "Workspaces", s: "How they look, how many", body: [{ from: "bar", g: "Workspaces", n: "" }] },
  { id: "barTitle", up: "bar", icon: "web_asset", n: "Window title", s: "How long it gets", body: [{ from: "bar", g: "Window title", n: "" }] },
  { id: "barTray", up: "bar", icon: "widgets", n: "System tray", s: "Colours, compact, hover menus", body: [{ from: "bar", g: "System tray", n: "" }] },
  { id: "barStatus", up: "bar", icon: "signal_cellular_alt", n: "Status icons", s: "Which ones show", body: [{ from: "bar", g: "Status icons", n: "" }] },
  { id: "barUpdates", up: "bar", icon: "deployed_code_update", n: "Updates icon", s: "Colour", body: [{ from: "bar", g: "Updates icon", n: "" }] },
  { id: "barPower", up: "bar", icon: "power_settings_new", n: "Power button", s: "Colour", body: [{ from: "bar", g: "Power button", n: "" }] },
  { id: "barClock", up: "bar", icon: "schedule", n: "Clock", s: "Time, date, colour", body: [{ from: "bar", g: "Clock", n: "" }] },
  { id: "barIsland", up: "bar", icon: "blur_on", n: "Live island", s: "Song, focus timer, changes", body: [{ from: "bar", g: "Live island widget", n: "" }] },
  { id: "barCommand", up: "bar", icon: "terminal", n: "Command", s: "Shows what a command prints", body: [{ from: "bar", g: "Your own widget", n: "" }] },
  { id: "dock", up: "panels", icon: "dock_to_bottom", n: "Dock", s: "Pinned apps, edge, size", body: [
    { hero: "dock", n: "Pinned apps", finds: [["Pinned apps", "Add, move and remove them"]] }, { from: "dock", g: "Dock", n: "Behaviour" } ] },
  { id: "launcher", up: "panels", icon: "apps", n: "App launcher", s: "Hero image, layout, search, tools, results", body: [
    { hero: "launcherHero", finds: [["Hero image", "A banner at the top of the launcher, from the wallpaper or your own picture"]] },
    { from: "launcher", g: "Hero image" }, { from: "launcher", g: "Apps" }, { from: "launcher", g: "Search" }, { from: "launcher", g: "Tools" }, { from: "launcher", g: "Results" },
    { hero: "launcher", n: "Hidden apps", finds: [["Hidden apps", "Keep apps out of the launcher"]] } ] },
  { id: "corners", up: "panels", icon: "pip", n: "Hot corners", s: "What a corner of the screen does", body: [{ from: "bar", g: "Hot corners", n: "" }] },
  { id: "windows", cat: "shell", icon: "select_window", n: "Windows", s: "Tiling, gaps, blur, animation, each app", body: [{ links: ["appRules"] }, { from: "windows", g: "Tiling" }, { from: "windows", g: "Look" }, { from: "windows", g: "Animation" }] },
  { id: "appRules", up: "windows", icon: "rule", n: "Rules per app", s: "How and where the windows of an app open", body: [{ hero: "appRules", finds: [["Rules per app", "How and where its windows open"], ["Float an app", "Always open it floating"], ["Open an app on a workspace", "Or on a certain screen"], ["Hide an app from screen sharing", "Others see a black window"]] }] },
  { id: "apps", cat: "shell", icon: "apps", n: "Apps", s: "Websites as apps, default apps, what starts at login", body: [{ links: ["sites"] }, { from: "apps", g: "Open with", n: "Default applications" }, { from: "apps", g: "At login" }] },
  { id: "sites", up: "apps", icon: "language", n: "Websites as apps", s: "Open a site in a window of its own", body: [{ hero: "sites", finds: [["Add a website", "As an app, without tabs or an address bar"], ["Web apps", "Name, address, icon, shortcut and browser of each"]] }] },
  { id: "services", cat: "shell", icon: "build", n: "Services", s: "Notifications, screenshots, recording", body: [
    { n: "Notifications", links: ["notifications"] }, { from: "capture", g: "Screenshots" }, { from: "capture", g: "Screen recording" }, { from: "capture", g: "Text from the screen" } ] },
  { id: "notifications", up: "services", icon: "notifications", n: "Notifications", s: "Where, how long, do not disturb, each app", body: [{ from: "notifications", g: "Notifications", n: "" },
    { hero: "notifApps", n: "For each app", finds: [["Notifications per app", "No popups, always show or block"], ["Mute an app", "Its notifications only wait in the sidebar"], ["Block an app", "None of its notifications"]] }] },
  { id: "region", cat: "shell", icon: "globe", n: "Language & region", s: "Weather, time zone, focus timer", body: [
    { from: "weather", g: "Weather" }, { from: "date", g: "Clock", n: "Time & date" }, { from: "date", g: "Focus timer" } ] },

  { id: "ai", cat: "ai", icon: "auto_awesome", n: "AI", s: "Themes, bars, skills, assistant", body: [
    { hero: "ai", n: "Coding agent", finds: [["Make a theme", "With Claude Code or OpenCode"], ["Make a whole look", "With Claude Code or OpenCode"], ["Make a bar", "With Claude Code or OpenCode"]] },
    { from: "assistant", g: "Coding agent", n: "", join: true },
    { hero: "skills", n: "Skills", finds: [["Install the skills", "Teach Claude Code and OpenCode about this shell"]] }, { from: "assistant", g: "Chat" }, { from: "assistant", g: "Translate" } ] },

  { id: "about", cat: "about", icon: "info", n: "About", s: "This PC, backup, reset", body: [
    { hero: "about", finds: [["System information", "Kernel, processor, graphics, memory, storage"], ["Run the doctor", "Check programs, Hyprland, links, settings, the log and the login screen"], ["Open Akari Hello", "Optional apps and tools, shortcuts and help"], ["Back up your settings", "Saves a copy next to settings.json"], ["Edit settings by hand", "Opens settings.json"], ["Reset everything", "Puts every setting back to how it came"]] } ] }
]

// Ids from before pages were grouped, for shortcuts, the bar's panels and the akari command: [page, block to scroll to].
var OLD = { appearance: ["colours"], wallpaper: ["wallpapers"], login: ["lock", "login"], capture: ["services", "record.dir"], assistant: ["ai"], weather: ["region"], date: ["region", "date.ntp"] }

// The page of a bar widget, by its name in Schema.MODULES. The others have no settings.
var WIDGETS = { launcher: "barLauncher", workspaces: "barSpaces", title: "barTitle", tray: "barTray", status: "barStatus", clock: "barClock", island: "barIsland", updates: "barUpdates", session: "barPower", command: "barCommand" }

var TOP = PAGES.filter(function (p) { return p.cat })
function page(id) { return PAGES.find(function (p) { return p.id === id }) }
// From the top page down to this one.
function chain(id) { var out = []; for (var p = page(id); p; p = page(p.up)) out.unshift(p.id); return out }
function rows(b) {
  if (!b.from) return []
  var all = Schema.PAGES.find(function (p) { return p.id === b.from }).groups.find(function (g) { return g.n === b.g }).rows
  return b.keys ? all.filter(function (r) { return b.keys.indexOf(r.k) >= 0 }) : all
}
function head(b) { return b.n !== undefined ? b.n : b.g || "" }
// Which page and block a page id, an old id or a setting's key means. Null when it is none of those.
function place(id) {
  if (OLD[id]) return { page: OLD[id][0], at: OLD[id][1] || "" }
  if (page(id)) return { page: id, at: "" }
  for (var i = 0; i < PAGES.length; i++) for (var j = 0; j < PAGES[i].body.length; j++)
    if (rows(PAGES[i].body[j]).some(function (r) { return r.k === id })) return { page: PAGES[i].id, at: id }
  return null
}
// Everything search can find: { p: page, n, s, at, more }. `more` is searched but not shown.
function index() {
  var out = []
  PAGES.forEach(function (p) {
    out.push({ p: p, n: p.n, s: p.s, at: "", more: "" })
    p.body.forEach(function (b) {
      (b.finds || []).forEach(function (f) { out.push({ p: p, n: f[0], s: f[1], at: b.hero, more: head(b) }) })
      rows(b).forEach(function (r) { out.push({ p: p, n: r.n, s: r.s, at: r.k, more: head(b) + " " + (typeof r.o === "object" ? r.o.map(function (o) { return o[1] }).join(" ") : "") }) })
    })
  })
  return out
}
// The names above each other: "Panels › Bar".
function trail(id) { return chain(id).map(function (i) { return page(i).n }).join(" › ") }
