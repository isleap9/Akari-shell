.pragma library
.import "Schema.js" as Schema
// Where everything sits in the settings window. Schema.js says what the settings are; this says which page shows them.
//
// PAGES: id, n: name, s: description, icon, and for pages in the side list a cat (cards of one category sit together).
// A page with `up` is a sub-page of that page. Its body is a list of blocks:
//   { hero, n, finds }      a custom block (SetParts.qml). finds = what search should know about it: [name, hint]
//   { from, g, n, drop }    a group of Schema.js rows: page and group name, n renames it, drop leaves out the ones another page shows
//   { pick, n }             rows from anywhere in Schema.js, by key
//   { links, n }            rows that open sub-pages
//   { also }                rows that open a setting on another page: [page, key, name, hint]
// Schema.js's own pages are not these: a generated bar may change what its page `bar` holds, so move a setting here, not there.
// join: true glues a group to the block above it
var PAGES = [
  // Look
  { id: "wallpapers", cat: "look", icon: "wallpaper", n: "Wallpaper", s: "Pictures, videos, movement", body: [
    { hero: "preview" },
    { hero: "wallpaper", n: "Choose", finds: [["Choose a wallpaper", "Pictures and videos from your folder"], ["Random wallpaper", ""], ["Search Wallhaven", "Find wallpapers on wallhaven.cc and save them to your folder"], ["Wallhaven filters", "Categories, purity, resolution, colour and sorting"]] },
    { from: "wallpaper", g: "Wallpaper", n: "Behaviour" }, { from: "wallpaper", g: "Movement", n: "Movement and weather" } ] },
  { id: "colours", cat: "look", icon: "palette", n: "Colours & style", s: "Theme, shapes, fonts", body: [
    { hero: "themes", n: "Theme", finds: [["Theme", "E-Ink, Mocha, Tokyo, Gruvbox, Rosé, Carbon, Latte, accent or from the wallpaper"]] }, { from: "appearance", g: "Colour" },
    { n: "Style", links: ["shapes", "fonts", "looks"] } ] },
  { id: "shapes", up: "colours", icon: "category", n: "Shapes & motion", s: "Roundness, see-through, outline, animation", body: [{ from: "appearance", g: "Surfaces", drop: ["look.lamp", "look.lampDay", "look.colorful"] }, { from: "appearance", g: "Motion" }] },
  { id: "fonts", up: "colours", icon: "text_fields", n: "Fonts & icons", s: "Families, sizes, icon theme", body: [
    { hero: "fonts" }, { from: "fonts", g: "Families" }, { from: "fonts", g: "Size" }, { from: "appearance", g: "Icons" }, { from: "fonts", g: "Rendering" } ] },
  { id: "looks", up: "colours", icon: "style", n: "Saved looks", s: "Keep, share and switch whole looks", body: [
    { hero: "looks", finds: [["Save the look you have now", "Shape, colours, fonts, widgets and windows"], ["Open the looks folder", "To share or add looks"]] } ] },
  { id: "desktop", cat: "look", icon: "widgets", n: "Desktop widgets", s: "Clock, lyrics, notes, music", body: [
    { hero: "desktop", finds: [["Arrange widgets", "Or right click the wallpaper"], ["Add a widget", "Clock, weather, music, system, calendar, to do, notes, visualiser with lyrics, picture"]] },
    { from: "desktop", g: "Widgets", n: "All widgets", drop: ["desk.lyrics", "desk.lyricsStyle", "desk.lyricsPlace"] },
    { n: "Clock", pick: ["desk.clock", "desk.scale", "desk.bg", "desk.blur", "desk.opacity", "desk.invert", "desk.shadow", "desk.shadowBlur", "desk.shadowOpacity", "desk.behind"] },
    { hero: "depth" }, { n: "Lyrics", pick: ["desk.lyrics", "desk.lyricsStyle", "desk.lyricsPlace"] } ] },
  { id: "lock", cat: "look", icon: "lock", n: "Lock & login", s: "Lock screen, login screen", body: [
    { n: "Lock screen", pick: ["lock.clock", "lock.blur", "lock.media", "lock.notifs"] }, { also: [["power", "idle.lock", "Lock after", "In Power"]] },
    { hero: "login", n: "Login screen", finds: [["Login screen", "SDDM, with a preview"]] }, { from: "login", g: "Look", n: "", join: true }, { n: "Advanced", pick: ["lock.app", "lock.pam"] } ] },

  // Bar and panels
  { id: "bar", cat: "panels", icon: "toolbar", n: "Bar", s: "Look, position, widgets", body: [
    { hero: "barLook", finds: [["Bar look", "Frame, Tabs, Ends, Notch, Island or Pills"], ["Position", "Which side of the screen the bar is on"]] },
    { n: "Widget style", pick: ["bar.pills", "look.colorful"] },
    { n: "Widget settings", links: ["barTray", "barStatus", "barClock", "barSpaces", "barLauncher", "barTitle", "barIsland", "barUpdates", "barUsage", "barPower", "barCommand"] },
    { hero: "barWidgets", n: "Arrange widgets", finds: [["Bar widgets", "Drag them between the three parts, click one for its settings"]] },
    { n: "The bar itself", links: ["barShape", "barWave", "barMade"] }, { from: "bar", g: "Bar", n: "When and where it shows" } ] },
  { id: "barShape", up: "bar", icon: "rounded_corner", n: "Size, shape & glow", s: "Thickness, frame, spacing, Lamplight", body: [{ from: "bar", g: "Size and shape", n: "" }, { n: "Glow", pick: ["look.lamp", "look.lampDay"] }] },
  { id: "barOwn", up: "bar", icon: "tune", n: "Only for this look", s: "Gap, length, place, shrinking", body: [{ from: "bar", g: "Only for this look", n: "" }] },
  { id: "barWave", up: "bar", icon: "graphic_eq", n: "Music visualiser", s: "Style, place, colour", body: [{ from: "bar", g: "Music visualiser", n: "" }] },
  { id: "barMade", up: "bar", icon: "auto_awesome", n: "More bars", s: "Ready-made ones, and bars AI draws for you", body: [
    { hero: "barDrawn", n: "Ready-made", finds: [["Ready-made bar", "Neon Blades, Beads, Ticket or Cockpit"]] },
    { hero: "bars", n: "Made with AI", finds: [["Generated bar", "Made with Claude Code or OpenCode"]] } ] },
  // Settings of one widget: listed on the Bar page, and a click on it in the widget board opens them too (WIDGETS).
  { id: "barTray", up: "bar", icon: "widgets", n: "System tray", s: "Colours, compact, hover menus", body: [{ from: "bar", g: "System tray", n: "" }] },
  { id: "barStatus", up: "bar", icon: "signal_cellular_alt", n: "Status icons", s: "Which ones show", body: [
    { pick: ["status.background", "status.inUse", "status.talk", "status.down", "status.locks", "status.sound", "status.mic", "status.layout", "status.net", "status.blue", "status.power", "status.bell"] } ] },
  { id: "barClock", up: "bar", icon: "schedule", n: "Clock", s: "Date, colour", body: [{ from: "bar", g: "Clock", n: "", drop: ["bar.clock"] }, { also: [["time", "bar.clock", "12 or 24 hours", "In Time & weather, for every clock"]] }] },
  { id: "barSpaces", up: "bar", icon: "workspaces", n: "Workspaces", s: "How they look, how many", body: [{ from: "bar", g: "Workspaces", n: "" }] },
  { id: "barLauncher", up: "bar", icon: "grid_view", n: "Launcher button", s: "Icon, colour", body: [{ from: "bar", g: "App launcher", n: "" }] },
  { id: "barTitle", up: "bar", icon: "web_asset", n: "Window title", s: "How long it gets", body: [{ from: "bar", g: "Window title", n: "" }] },
  { id: "barIsland", up: "bar", icon: "blur_on", n: "Live island", s: "Song, focus timer, changes", body: [{ from: "bar", g: "Live island widget", n: "" }] },
  { id: "barUpdates", up: "bar", icon: "deployed_code_update", n: "Updates icon", s: "When it shows, colour", body: [{ pick: ["updates.always", "bar.updatesBg", "bar.updatesColor"] }] },
  { id: "barUsage", up: "bar", icon: "data_usage", n: "AI usage", s: "Which limit it shows", body: [{ pick: ["ai.usage"] }] },
  { id: "barPower", up: "bar", icon: "power_settings_new", n: "Power button", s: "Colour", body: [{ from: "bar", g: "Power button", n: "" }] },
  { id: "barCommand", up: "bar", icon: "terminal", n: "Command", s: "Shows what a command prints", body: [{ from: "bar", g: "Your own widget", n: "" }] },
  { id: "dashboard", cat: "panels", icon: "dashboard", n: "Dashboard & sidebar", s: "Tabs, quick settings", body: [
    { n: "Dashboard", pick: ["dashboard.enabled", "dashboard.showClockSeconds"] }, { from: "dashboard", g: "Tabs" }, { from: "dashboard", g: "Performance widgets", n: "In the Performance tab" },
    { n: "Sidebar", pick: ["bar.controls"] } ] },
  { id: "launcher", cat: "panels", icon: "apps", n: "Launcher", s: "Apps, search, tools", body: [
    { from: "launcher", g: "Apps" }, { from: "launcher", g: "Search" },
    { n: "Tools", pick: ["launcher.clipboard", "launcher.emoji", "launcher.paste", "launcher.translate", "translate.to", "launcher.files"] }, { from: "launcher", g: "Results" },
    { hero: "launcherHero", n: "Hero image", finds: [["Hero image", "A banner at the top of the launcher, from the wallpaper or your own picture"]] },
    { from: "launcher", g: "Hero image", n: "", join: true }, { hero: "launcher", n: "Hidden apps", finds: [["Hidden apps", "Keep apps out of the launcher"]] } ] },
  { id: "dock", cat: "panels", icon: "dock_to_bottom", n: "Dock", s: "Pinned apps, edge, size", body: [{ hero: "dock", n: "Pinned apps", finds: [["Pinned apps", "Add, move and remove them"]] }, { from: "dock", g: "Dock", n: "Behaviour" }] },
  { id: "notifications", cat: "panels", icon: "notifications", n: "Notifications", s: "Do not disturb, place, each app", body: [
    { pick: ["notif.dnd", "notif.fullscreen", "notif.history"] }, { n: "How they appear", pick: ["notif.island", "notif.pos", "notif.screen", "notif.time", "notif.width", "notif.max"] },
    { hero: "notifApps", n: "For each app", finds: [["Notifications per app", "No popups, always show or block"], ["Mute an app", "Its notifications only wait in the sidebar"], ["Block an app", "None of its notifications"]] } ] },
  { id: "opening", cat: "panels", icon: "web_traffic", n: "Pointing & corners", s: "What opens when you point, drag, or use a corner", body: [
    { from: "bar", g: "Pointing" },
    { n: "Opens when you point at", pick: ["dashboard.showOnHover", "drawers.sidebarHover", "drawers.launcherHover", "drawers.levelsHover", "drawers.toolsHover", "drawers.statusHover", "drawers.updatesHover", "drawers.aiHover"] },
    { from: "bar", g: "Hot corners" }, { n: "Files", pick: ["bar.shelf"] },
    { n: "How far to drag", pick: ["dashboard.dragThreshold", "drawers.launcherDrag", "drawers.sidebarDrag", "drawers.powerDrag", "drawers.barDrag"] } ] },

  // Apps and windows
  { id: "windows", cat: "apps", icon: "select_window", n: "Windows", s: "Tiling, gaps, blur, rules", body: [{ links: ["appRules"] }, { from: "windows", g: "Tiling" }, { from: "windows", g: "Look" }, { from: "windows", g: "Animation" }] },
  { id: "appRules", up: "windows", icon: "rule", n: "Rules per app", s: "How and where the windows of an app open", body: [
    { hero: "appRules", finds: [["Rules per app", "How and where its windows open"], ["Float an app", "Always open it floating"], ["Open an app on a workspace", "Or on a certain screen"], ["Hide an app from screen sharing", "Others see a black window"]] } ] },
  { id: "apps", cat: "apps", icon: "grid_view", n: "Apps", s: "Default apps, websites, at login", body: [{ from: "apps", g: "Open with", n: "Default apps" }, { n: "More", links: ["sites"] }, { from: "apps", g: "At login" }] },
  { id: "sites", up: "apps", icon: "language", n: "Websites as apps", s: "Open a site in a window of its own", body: [
    { hero: "sites", finds: [["Add a website", "As an app, without tabs or an address bar"], ["Web apps", "Name, address, icon, shortcut and browser of each"]] } ] },
  { id: "keybinds", cat: "apps", icon: "keyboard_command_key", n: "Shortcuts", s: "Every key combination", body: [{ hero: "keybinds", finds: [["Shortcuts", "Add, change and remove them"]] }] },
  { id: "capture", cat: "apps", icon: "screenshot_region", n: "Screenshots & recording", s: "Preview, folder, text from the screen", body: [{ from: "capture", g: "Screenshots" }, { from: "capture", g: "Screen recording" }, { from: "capture", g: "Text from the screen" }] },

  // Devices
  { id: "network", cat: "devices", icon: "wifi", n: "Network", s: "Wi-Fi, ethernet", body: [
    { hero: "network", finds: [["Wi-Fi", "Turn it on, join and forget networks"], ["Wired", "Ethernet"], ["Advanced connections", "VPN, fixed addresses and more"]] } ] },
  { id: "bluetooth", cat: "devices", icon: "bluetooth", n: "Bluetooth", s: "Pair and connect", body: [
    { hero: "bluetooth", finds: [["Bluetooth", "Pair, connect and forget devices"], ["Discoverable", "Let nearby devices find this PC"], ["Look for new devices", "Pair something new"]] } ] },
  { id: "displays", cat: "devices", icon: "monitor", n: "Displays", s: "Layout, resolution, night light", body: [
    { hero: "displays", finds: [["Resolution", "For each screen"], ["Refresh rate", "For each screen"], ["Scale", "For each screen"], ["Rotation", "For each screen"], ["Main display", "Shows the dock and volume level"], ["Arrange screens", "Drag them to match your desk"]] },
    { from: "displays", g: "Night light" }, { from: "displays", g: "All displays" } ] },
  { id: "sound", cat: "devices", icon: "volume_up", n: "Sound", s: "Devices, apps, equaliser", body: [
    { hero: "sound", finds: [["Output", "Volume and speakers"], ["Several outputs at once", "Speakers and a headset together"], ["Input", "Level and microphones"]] },
    { n: "More", links: ["mixer", "dictation"] }, { from: "sound", g: "Behaviour" }, { from: "sound", g: "Media", n: "Music" },
    { also: [["barWave", "bar.wave", "Music visualiser", "In Bar"], ["desktop", "desk.lyrics", "Lyrics on the wallpaper", "In Desktop widgets"]] },
    { hero: "equaliser", n: "Equaliser", finds: [["Equaliser", "Ten bands, through EasyEffects"]] } ] },
  { id: "mixer", up: "sound", icon: "tune", n: "App volumes", s: "Each app on its own", body: [{ hero: "mixer" }] },
  { id: "dictation", up: "sound", icon: "speech_to_text", n: "Dictation", s: "Talk, and it is typed for you", body: [
    { hero: "dictation", finds: [["Dictation", "Speech to text, on this PC only"], ["Dictation shortcut", "Hold it and talk"], ["Speech model", "Download or remove it"]] },
    { from: "dictation", g: "Behaviour", drop: ["status.talk"] } ] },
  { id: "pointer", cat: "devices", icon: "mouse", n: "Mouse & keyboard", s: "Speed, touchpad, layouts", body: [
    { from: "pointer", g: "Mouse" }, { from: "pointer", g: "Touchpad" }, { hero: "pointer", n: "Pointer", finds: [["Pointer theme", "How the pointer looks"]] },
    { from: "pointer", g: "Pointer", n: "", join: true }, { from: "keyboard", g: "Layout", n: "Keyboard" }, { from: "keyboard", g: "Typing" } ] },

  // System
  { id: "power", cat: "system", icon: "bolt", n: "Power", s: "Power mode, lock and sleep timers", body: [{ hero: "power", finds: [["Power mode", "Saver, balanced or performance"]] }, { from: "power", g: "When idle" }] },
  { id: "time", cat: "system", icon: "schedule", n: "Time & weather", s: "Clock, time zone, weather, focus timer", body: [
    { n: "Time and date", pick: ["bar.clock", "date.ntp", "date.zone", "date.first"] }, { from: "weather", g: "Weather" }, { from: "date", g: "Focus timer" } ] },
  { id: "updates", cat: "system", icon: "update", n: "Updates", s: "Arch, the AUR and Akari", body: [
    { hero: "updates", finds: [["Install updates", "What is waiting, from Arch, the AUR and Akari"], ["Check now", "Look for updates"]] },
    { from: "apps", g: "System updates", n: "Behaviour", drop: ["updates.always"] } ] },
  { id: "ai", cat: "system", icon: "auto_awesome", n: "AI", s: "Themes, bars, chat, skills", body: [
    { hero: "ai", n: "Make something", finds: [["Make a theme", "With Claude Code or OpenCode"], ["Make a whole look", "With Claude Code or OpenCode"], ["Make a bar", "With Claude Code or OpenCode"]] },
    { from: "assistant", g: "Coding agent", n: "", join: true }, { from: "assistant", g: "Chat", drop: ["ai.usage"] },
    { hero: "skills", n: "Skills", finds: [["Install the skills", "Teach Claude Code and OpenCode about this shell"]] } ] },
  { id: "about", cat: "system", icon: "info", n: "About", s: "This PC, backup, reset", body: [
    { hero: "about", finds: [["System information", "Kernel, processor, graphics, memory, storage"], ["Run the doctor", "Check programs, Hyprland, links, settings, the log and the login screen"], ["Open Akari Hello", "Optional apps and tools, shortcuts and help"], ["Back up your settings", "Saves a copy next to settings.json"], ["Edit settings by hand", "Opens settings.json"], ["Reset everything", "Puts every setting back to how it came"]] } ] }
]

// Ids pages had before January 2027 and earlier, for shortcuts, the bar's panels and the akari command: [page, block to scroll to].
var OLD = { style: ["colours"], input: ["pointer"], keyboard: ["pointer", "keyboard.layout"], panels: ["bar"], barOpening: ["opening"], corners: ["opening", "corners.tl"], services: ["capture"], region: ["time"],
  appearance: ["colours"], wallpaper: ["wallpapers"], login: ["lock", "login"], assistant: ["ai"], weather: ["time", "weather.on"], date: ["time", "date.ntp"] }

// The page of a bar widget, by its name in Schema.MODULES. The others have no settings.
var WIDGETS = { launcher: "barLauncher", workspaces: "barSpaces", title: "barTitle", tray: "barTray", status: "barStatus", clock: "barClock", island: "barIsland", updates: "barUpdates", usage: "barUsage", session: "barPower", command: "barCommand" }

var TOP = PAGES.filter(function (p) { return p.cat })
function page(id) { return PAGES.find(function (p) { return p.id === id }) }
// From the top page down to this one.
function chain(id) { var out = []; for (var p = page(id); p; p = page(p.up)) out.unshift(p.id); return out }
var ROWS = {}
Schema.PAGES.forEach(function (p) { p.groups.forEach(function (g) { g.rows.forEach(function (r) { ROWS[r.k] = r }) }) })
function rows(b) {
  if (b.pick) return b.pick.map(function (k) { return ROWS[k] })
  if (!b.from) return []
  var all = Schema.PAGES.find(function (p) { return p.id === b.from }).groups.find(function (g) { return g.n === b.g }).rows
  return b.drop ? all.filter(function (r) { return b.drop.indexOf(r.k) < 0 }) : all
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
// The names above each other: "Bar › Clock".
function trail(id) { return chain(id).map(function (i) { return page(i).n }).join(" › ") }
