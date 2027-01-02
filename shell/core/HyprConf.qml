pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "Schema.js" as Schema

// Hyprland's side of the settings: ~/.config/hypr/akari.lua and the files in akari/ that it loads. Sys says when to write().
Singleton {
  id: root
  readonly property var o: Cfg.o
  property var appCommands: []         // [{ command, id, name }] from arch/extras.json
  FileView {
    id: extrasFile
    path: Quickshell.shellDir + "/../arch/extras.json"
    printErrors: false
    onLoaded: {
      try {
        const list = []
        for (const g of (JSON.parse(text()).groups ?? [])) for (const it of (g.items ?? [])) if (it.command) list.push({ command: it.command, id: it.id, name: it.name })
        root.appCommands = list
        if (Cfg.ready) root.write()
      } catch (e) { root.appCommands = [] }
    }
  }
  function action(id, custom) {
    const a = Schema.ACTIONS.find((x) => x.a === id), J = JSON.stringify
    if (!a) return ""
    if (a.lua) return a.lua
    if (a.space) return "function() akariSpace(" + J(a.space) + ", " + J(" " + Schema.SPACES[a.space][0].join(" ") + " ") + ", " + J(Schema.SPACES[a.space][1]) + ") end"
    const cmd = a.ipc ? "qs -c akari ipc call shell " + a.ipc : a.cmd ? a.cmd : a.app === "terminal" ? o.apps.terminal
      : a.app ? "gtk-launch " + (o.apps[a.app] || (a.app === "files" ? "thunar" : "firefox")).replace(/\.desktop$/, "") : custom || "true"
    const app = root.appCommands.find((x) => x.command === cmd)
    if (app) {
      const run = "command -v " + Sys.q(cmd) + " >/dev/null || { notify-send -a Akari " + Sys.q(app.name + " is not installed") + " " + Sys.q("Open Akari Hello to get it") + "; exit; }; exec " + Sys.q(cmd)
      return "hl.dsp.exec_cmd(" + J("sh -c " + Sys.q(run)) + ")"
    }
    return "hl.dsp.exec_cmd(" + J(cmd) + ")"
  }
  readonly property var spacesUsed: Object.keys(Schema.SPACES).filter((n) => o.keys.some((b) => b.k && Schema.ACTIONS.find((x) => x.a === b.a)?.space === n))
  // The space an app always opens in, while a shortcut uses it. c: its window classes.
  function spaceOf(c) { return spacesUsed.find((n) => c.some((x) => Schema.SPACES[n][0].includes(x.toLowerCase()))) ?? "" }
  // What the user chose for each app, with anything that isn't right left out: [{ n: name, c: window classes, as, size, space, stay,
  // screen, see: opacity, awake, hide }].
  readonly property var appRules: (Array.isArray(o.win.rules) ? o.win.rules : []).filter((r) => r && Array.isArray(r.c) && r.c.length && r.c.every((c) => typeof c === "string" && c)).map((r) => ({
    n: String(r.n || r.c[0]), c: r.c, as: ["float", "maximize", "fullscreen"].includes(r.as) ? r.as : "", size: [40, 60, 80].includes(r.size) ? r.size : 0, space: r.space >= 1 && r.space <= 10 ? Math.round(r.space) : 0, stay: r.stay === true,
    screen: typeof r.screen === "string" ? r.screen : "", see: r.see >= 30 && r.see < 100 ? Math.round(r.see) : 100, awake: r.awake === true, hide: r.hide === true }))
  // The files in ~/.config/hypr/akari, by name, in the order akari.lua loads them.
  function lua() {
    const J = JSON.stringify, w = o.win, m = o.mouse, k = o.keyboard, t = o.touchpad, g = Sys.game, files = {}
    let out
    const add = (s) => out.push(s), file = (name) => { out = files[name] = [] }
    file("monitors")
    for (const [name, d] of Object.entries(o.displays.each)) {
      if (d.off) { add("hl.monitor({ output = " + J(name) + ", disabled = true })"); continue }
      add("hl.monitor({ output = " + J(name) + ", mode = " + J(d.mode || "preferred") + ", position = " + J(d.x === undefined ? "auto" : d.x + "x" + d.y) + ", scale = " + (d.scale || 1) + ", transform = " + (d.transform || 0) + " })")
    }
    file("pointer")
    if (o.pointer.theme) add("hl.env(\"XCURSOR_THEME\", " + J(o.pointer.theme) + ")\nhl.env(\"HYPRCURSOR_THEME\", " + J(o.pointer.theme) + ")")
    add("hl.env(\"XCURSOR_SIZE\", \"" + o.pointer.size + "\")\nhl.env(\"HYPRCURSOR_SIZE\", \"" + o.pointer.size + "\")")
    add(`hl.config({
  cursor = { hide_on_key_press = ${o.pointer.hideTyping}, inactive_timeout = ${o.pointer.hideAfter} },
})`)
    file("look")
    add(`hl.config({
  general = {
    layout = ${J(w.layout)}, gaps_in = ${g ? 0 : w.gapIn}, gaps_out = ${g ? 0 : w.gapOut}, border_size = ${w.border},
    allow_tearing = ${o.displays.tearing || g},
    col = { active_border = "rgb(${Sys.hex(Theme.primary)})", inactive_border = "rgb(${Sys.hex(Theme.outlineVariant)})" },
  },
  decoration = {
    rounding = ${g ? 0 : w.radius}, rounding_power = ${w.power.toFixed(1)}, inactive_opacity = ${(g ? 1 : w.inactive / 100).toFixed(2)}, dim_inactive = ${w.dim && !g}, dim_strength = 0.2,
    shadow = { enabled = ${w.shadow && !g}, range = 24, render_power = 3, color = "rgba(00000055)" },
    blur = { enabled = ${w.blur && !g}, size = ${w.blurSize}, passes = 3 },
  },
  misc = { vrr = ${o.displays.vrr}, disable_hyprland_logo = true, disable_splash_rendering = true, allow_session_lock_restore = true, font_family = ${J(o.fonts.ui)} },
})`)
    file("input")
    add(`hl.config({
  input = {
    kb_layout = ${J(Sys.layouts.join())}, kb_variant = ${J(k.variant + (k.variant && Sys.layouts[1] ? "," : ""))}, kb_options = ${J([Sys.layouts[1] ? k.toggle : "", k.options].filter((x) => x).join())},
    repeat_rate = ${k.rate}, repeat_delay = ${k.delay}, numlock_by_default = ${k.numlock},
    sensitivity = ${(m.speed / 100).toFixed(2)}, accel_profile = ${J(m.accel)}, natural_scroll = ${m.natural},
    scroll_factor = ${m.scroll.toFixed(1)}, left_handed = ${m.left}, follow_mouse = ${m.focus},
    touchpad = { tap_to_click = ${t.tap}, natural_scroll = ${t.natural}, disable_while_typing = ${t.typing} },
  },
})`)
    if (t.swipe) add("hl.gesture({ fingers = " + t.swipe + ", direction = \"horizontal\", action = \"workspace\" })")
    file("animations")
    add(`hl.config({
  animations = { enabled = ${w.anim !== "off" && !g} },
})`)
    const speed = { spring: 1, smooth: 1.3, snappy: 0.6 }[w.anim] || 1, S = (n) => (n * speed).toFixed(1)
    add(`hl.curve("akari", { type = "bezier", points = { {0.2, 1}, {0.3, 1} } })
hl.curve("akariSpring", { type = "spring", mass = 1, stiffness = 210, damping = 21 })
hl.animation({ leaf = "windows", enabled = true, speed = ${S(4.5)}, ${w.anim === "spring" ? "spring = \"akariSpring\"" : "bezier = \"akari\""}, style = "popin 85%" })
hl.animation({ leaf = "fade", enabled = true, speed = ${S(3)}, bezier = "akari" })
hl.animation({ leaf = "border", enabled = true, speed = ${S(5)}, bezier = "akari" })
hl.animation({ leaf = "workspaces", enabled = true, speed = ${S(5)}, bezier = "akari", style = ${J(w.spaces)} })`)
    file("rules")
    add(`hl.layer_rule({ name = "akari", match = { namespace = "akari.*" }, no_anim = true, blur = ${o.look.blur && o.look.opacity < 100 && !g}, ignore_alpha = 0.3 })
hl.layer_rule({ name = "bar-wave", match = { namespace = "bar-wave-akari" }, no_anim = true })
hl.window_rule({ name = "akari-picture", match = { title = "^Choose your picture$" }, float = true, center = true, size = "900 600" })
hl.window_rule({ name = "akari-settings", match = { class = "^org.quickshell$", title = "^Settings$" }, float = true, center = true })
hl.window_rule({ name = "akari-hello", match = { class = "^org.quickshell$", title = "^Akari Hello$" }, float = true, center = true })
hl.window_rule({ name = "akari-shot", match = { class = "^org.quickshell$", title = "^Edit screenshot$" }, float = true, center = true })`)
    // Only the spaces that have a shortcut, or their apps would open where you can't get to them.
    file("spaces")
    const used = spacesUsed
    if (used.length) add(`-- Shows or hides a space. Starts its app when it isn't running, and fetches its windows from other workspaces.
function akariSpace(name, classes, cmd)
  local space, there, fetched = "special:" .. name, false, false
  for _, w in ipairs(hl.get_windows()) do
    if classes:find(" " .. w.class:lower() .. " ", 1, true) then
      there = true
      if not w.workspace or w.workspace.name ~= space then
        hl.dispatch(hl.dsp.window.move({ window = "address:" .. w.address, workspace = space, follow = false }))
        fetched = true
      end
    end
  end
  local now = hl.get_active_special_workspace()
  local open = now and now.name == space
  if not there and not open then hl.exec_cmd(cmd) end
  if not (open and fetched) then hl.dispatch(hl.dsp.workspace.toggle_special(name)) end
end`)
    for (const n of used) add(`hl.workspace_rule({ workspace = "special:${n}", gaps_out = 60 })
hl.window_rule({ name = "akari-${n}", match = { class = "(?i)^(${Schema.SPACES[n][0].join("|")})$" }, workspace = "special:${n}" })`)
    // After the spaces, because the last rule that fits wins.
    file("apps")
    appRules.forEach((r, i) => {
      const own = "match = { class = " + J("^(?i:" + r.c.map((c) => c.replace(/[^\w\s-]/g, "\\$&")).join("|") + ")$"), name = "hl.window_rule({ name = \"akari-app-" + i, all = [], main = []
      // What floats by itself is a dialog or something small, so how the app opens leaves that alone.
      if (r.as === "float") { main.push("float = true", "center = true"); if (r.size) main.push("size = \"monitor_w*" + r.size / 100 + " monitor_h*" + r.size / 100 + "\"") }
      else if (r.as) main.push(r.as + " = true")
      if (!spaceOf(r.c)) {
        if (r.space) all.push("workspace = \"" + r.space + (r.stay ? " silent" : "") + "\"")
        else if (r.screen) all.push("monitor = " + J(r.screen))
      }
      if (r.see < 100) all.push("opacity = \"" + r.see / 100 + " " + r.see / 100 + " 1\"")
      if (r.awake) all.push("idle_inhibit = \"focus\"")
      if (r.hide) all.push("no_screen_share = true")
      if (main.length) add(name + "-main\", " + own + ", float = false }, " + main.join(", ") + " })")
      if (all.length) add(name + "\", " + own + " }, " + all.join(", ") + " })")
    })
    file("binds")
    for (const b of o.keys) { const a = action(b.a, b.c); if (b.k && a) add("hl.bind(" + J(b.k) + ", " + a + ")") }
    // On release, and Hyprland itself skips it when Super was used for a shortcut, a drag or scrolling.
    if (o.launcher.tap) add("hl.bind(\"SUPER + SUPER_L\", " + action("launcher") + ", { release = true, non_consuming = true })")
    const step = o.sound.step
    add(`hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume -l ${o.sound.boost ? 1.5 : 1} @DEFAULT_AUDIO_SINK@ ${step}%+"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ ${step}%-"), { locked = true, repeating = true })
hl.bind("XF86AudioMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), { locked = true })`)
    file("autostart")
    if (o.apps.startup.trim()) add("hl.on(\"hyprland.start\", function()\n" + o.apps.startup.split(";").filter((c) => c.trim()).map((c) => "  hl.exec_cmd(" + J(c.trim()) + ")").join("\n") + "\nend)")
    const head = "-- Written by Akari's settings. Change things there, or put your own lines in custom.lua.", texts = {}
    for (const name in files) texts["akari/" + name] = [head, ...files[name]].join("\n\n") + "\n"
    texts.akari = head + "\n" + Object.keys(files).map((name) => "require(\"akari." + name + "\")").join("\n") + "\n"
    return texts
  }
  property var luaNow: ({})
  function write() { wait.restart() }
  // Writes only what changed, and akari.lua last, so it never loads a file that isn't there yet.
  Timer { id: wait; interval: 400; onTriggered: {
    if (luaWrite.running) { restart(); return }
    const now = root.lua(), changed = Object.keys(now).filter((n) => now[n] !== root.luaNow[n])
    if (!changed.length) return
    root.luaNow = now
    luaWrite.command = ["sh", "-c", 'cd "$1" && mkdir -p akari || exit; shift; while [ $# -gt 1 ]; do printf %s "$2" > "$1.lua.new" && mv -f "$1.lua.new" "$1.lua" || exit; shift 2; done; hyprctl reload', "sh", Cfg.conf + "/hypr"].concat(...changed.map((n) => [n, now[n]]))
    luaWrite.running = true
  } }
  Process { id: luaWrite; onExited: (code) => { if (code) root.luaNow = {}; later.restart() } }
  Timer { id: later; interval: 700; onTriggered: Sys.refreshMonitors() }
}
