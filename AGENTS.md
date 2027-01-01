# akari-shell

A Quickshell (QML) desktop shell for Arch Linux and Hyprland. Material 3 Expressive, with a live island as its own signature. The owner does not want it to look like end-4's illogical-impulse. Ideas come from end-4, Caelestia, end4-pC, Ambxst, iNiR and Tide Island (several are GPL-3.0), so never copy code from them: write everything fresh.

## Working rules

1. Work in small steps. After each one, run `qs -c akari` and fix every error and warning.
2. Never invent Quickshell or Hyprland APIs. Check https://quickshell.org/docs and https://wiki.hypr.land first.
3. Never delete or overwrite the user's files outside this repo. Back up anything that has to move.
4. Don't install packages silently. List them and let the user decide.
5. The user's shell is fish: no heredocs in commands meant for their terminal. Scripts start with `#!/usr/bin/env bash`.
6. NVIDIA GPU: keep shader effects light and animation cheap.
7. Commit after each working step with a clear message.
8. The default binds in `Schema.js` are the user's own. Don't change, add or remove any unless they ask.

## Layout

- `shell/shell.qml`: entry point and IPC, the only file at the top. Everything else is in a folder:
  - `core/`: settings (`Cfg`, `Schema.js`, `Places.js`), colours (`Theme`, `Themes`, `Scheme.js`), `Sys`, saved looks and bars, colours for other apps
  - `services/`: singletons with data and no looks (weather, media, notifications, wallpapers, recorder, ...)
  - `ui/`: the shared pieces (`Btn`, `Say`, `Icon`, `Move`, `Pad`, ...)
  - `bar/`: the bar in all its shapes, its widgets (`Mod`), the island and the dock
  - `panels/`: what the bar opens. `launcher/`, `notifications/`, `ai/` (the chat), `game/` (the game bar)
  - `desktop/`: the wallpaper itself and the widgets on it. `wallpaper/`: the picker. `lock/`: lock screen and password prompts
  - `settings/`: the settings window. `settings/pieces/`: its rows and controls. `settings/pages/`: the custom blocks of its pages
  - `shot/`: the screenshot editor
  - `hello/`: `Hello.qml`, the Akari Hello window, lazy loaded like Settings
  - `shaders/`
- A file sees the types in its own folder. For another folder it needs `import qs.core`, `import qs.settings.pieces` and so on, after the Qt and Quickshell imports. JavaScript goes by path: `import "../core/Schema.js" as Schema`. "X is not a type" nearly always means a missing import.
- Quickshell only prepares folders that some file imports. `shell.qml` imports `qs.lock` for that reason, although it loads `Lock.qml` by name.
- File names below are without their folder.
- `Schema.js`: every setting, its default and its label, plus themes, widgets and shortcut actions. Start here.
- `Cfg.qml`: the settings store. Read `Cfg.o.bar.size`, write `Cfg.set("bar.size", 52)`.
- `Theme.qml`: colours, type, motion. `Scheme.js`: makes the Material colours. `Sys.qml`: applies settings to the system and writes `~/.config/hypr/akari.lua` and the files it loads from `akari/`, one for each `file(...)` in `lua()`.
- `Bar.qml`: the frame, the bar it turns into, and the drawers that grow from it. `Mod.qml`: bar widgets. `PanelContent.qml`: panels.
- `Launcher.qml` and `Spaces.qml`: search and the workspace overview. `FrameSide.qml`: quick settings. `DeskClock.qml`: the wallpaper clock.
- `Prefs.qml`: the settings window. `Places.js`: which page shows which setting, and where the old page ids went. `Set*.qml`: its pieces, with the custom blocks listed in `SetParts.qml`.
- `skills/`: skills for Claude Code and OpenCode, linked into `~/.claude/skills` by `akari skills install`. `bin/akari`: the command line tool they use.
- `sddm/`: the login screen theme, copied to `/usr/share/sddm/themes/akari`. `Sys.writeLogin()` feeds it through `/var/lib/akari`. It looks like `LockFace.qml`: change both. `Forms.js` there is a link to the shell's. SDDM runs on X11 without a window manager, with a window for each screen, so the theme picks the largest one itself (`mine`), asks for the keyboard and goes to the front. Test it with two screens, side by side and mirrored.
- `arch/setup.sh`: installs the whole system from the Arch ISO (partitions, Limine, snapshots, account). `install.sh` starts it when it runs there, and it runs `install.sh` for the new user with `AKARI_AUTO=1`. So every question in `install.sh` goes through `sure`, with an answer for when nobody is there. `install.sh` checks `settings.json` at the start and leaves `~/.local/state/akari/hello` when there was none or `AKARI_AUTO` is set, so Akari Hello opens once on a fresh install and never for an existing user. `arch/cachyos.gpg` is the key of CachyOS's repository, which has to stay last in `pacman.conf`. Test changes in a virtual machine with the ISO, beside a Windows partition too.
- `arch/extras.json`: the single list of optional packages for Akari Hello, read by `bin/akari` and by `Sys.qml`. Apps list one `command` each; gaming adds the card's Vulkan package, and `lib32-nvidia-utils` only for an exact installed `nvidia-utils`. `arch/hello.sh` holds the shared catalogue, `pacman -T` installed checks (providers count as installed; exact names still matter for `ifInstalled`), multilib backup/enable and yay install helpers for Akari Hello. It is not sourced by `install.sh`; the installer only keeps the NVIDIA driver and reads `multilib` to include `lib32-nvidia-utils` when it is already on.
- `arch/ui.sh`: how the installer looks, in plain bash, because the ISO has no `gum`. `setup.sh` asks one question per screen (`questions`, each an `ask_*` function that sets `go` to `next` or `back`), then shows `plan` as progress, one `ui_next` per step, while all output goes to the log. `install.sh` only uses the logo, `ui_say` and `ui_sure`, which scroll along. Use only characters the console's own font has.
- The short install link, `https://isleap9.github.io/akari`, is the file `akari` in the repo `isleap9.github.io`. It loads `install.sh` from `main` here, so don't move or rename that.
- `win.rules` holds the rules per app. `Sys.appRules` is the same with anything wrong left out: read that. `lua()` writes them after the spaces, because the last rule that fits wins. How an app opens only counts for windows that don't float by themselves (`float = false`), or its dialogs would become as big as its main window. It is personal: `Presets.qml` keeps it out of shared looks.
- `SPACES` in `Schema.js`: the apps with a special workspace of their own. `lua()` writes the rules for one only while a shortcut uses it.
- `app/`: the launcher entry and icon of Akari Hello, linked into `~/.local/share` by `install.sh`.
- `hypr/`: copied once to `~/.config/hypr` by `install.sh`. `hyprland.lua` only loads `modules/`, then `akari`, then `custom.lua`, which is the user's. A new module needs a `require` line there, and Hyprland stops reading a file at a `require` of something missing.

## Conventions

- The look is Material 3 Expressive. Use the shared pieces: `Btn`, `Slide`, `Field`, `Wave`, `MShape`, `Ripple`, and `Move` for motion.
- Surfaces go `bg`, `low`, `card`, `high`, `ctl`. Coloured fills come in pairs from `Theme`: `primaryC` with `primaryInk`, `secondC` with `secondInk`, `thirdC` with `thirdInk`, `badC` with `badInk`, `accent` with `ink`.
- Set text weight with `Txt { weight: ... }`, not `font.weight`.
- Nothing may animate forever while every panel is closed. The bar window covers the screen, so it would redraw constantly, also during games.
- Text in the bar that changes often needs a fixed width, or the bar re-centres, and redraws, on every change.
- A `Shape` used as a mask has to be visible, or Qt never draws it.
- Hyprland config is Lua: comments are `--`, and dispatchers are `hl.dsp.*`.
- Take every colour from `Theme` and every duration from `Theme.ms()`, so themes and the animation setting always apply.
- `Scheme.js` gives exactly the colours of Google's material-color-utilities (2025 spec, phone, normal contrast). Its numbers are not tuning knobs: compare with Google's code after touching it. `Scheme.analyse()` picks the seed, dark or light, and the style from the wallpaper.
- Don't name a property `onSomething` with a capital after `on`: QML treats it as a signal handler.
- `mask` regions must not depend on items under a moving `transform`; use plain numbers, as `Bar.qml` does.

## Services added for the dashboard
- `Weather`, `Lyrics`, `Cava`, `Perf`, `Bright`, `Recorder` and `Updates` are singletons without any looks, so a restyle never touches them.
- `Perf.users`, `Cava.users` and `Lyrics.wants` switch the work on. Whatever shows them raises the count and lowers it again, so nothing runs while panels are closed.
- The AI chat (`Chat.qml`) is the dashboard's `ai` tab. `panel ai` leads there, or to a panel of its own when the tab is off. While `Bar.deep` is true it has the keyboard and pointing can't close it. The rest of the dashboard never takes the keyboard when it opens by pointing (`passive`). `Ai.qml` holds one conversation per assistant: `AiTalk` runs Claude Code and OpenCode through `akari ai chat`, `AiServer` talks to a model server.
- `ChatMenu.qml` is the list after a `/`. Its commands act by themselves, except the skills and what `AiTalk` passes on (`/compact`, `/context`). Models, earlier chats and plan usage come from `akari ai models|sessions|history|usage`, which cost nothing.
- `notif.apps` says what each app may do, by the name it sends (`Notifs.named()`), which is often not the name of its desktop entry. So the settings list only apps that have sent something. It is personal: `Presets.qml` keeps it out of shared looks.
- `Notifs.code()` finds the verification code in a notification, for its copy button. `wl-copy --sensitive` keeps it out of cliphist.
- `Clips` holds the clipboard's favourites, each a copy of its own in `~/.local/state/akari/clips`, because cliphist forgets old things. The launcher's clipboard view (`clipRows`) joins them with the history. Two pictures can look the same in cliphist's list, so those match by number only. `Clips.give()` copies and then presses paste in the window you were in, with Shift in terminals.
- `Updates` also counts Akari itself, through `akari update --check`, which fetches from the server of the current branch. `akari update` only fast-forwards, so it never touches uncommitted work, and then restarts the shell. The chat may not run it.
- `AiUsage` looks up the plans only while `users` is above 0 or someone opens its panel.
- Nobody can approve anything in the chat, so what the agents may do is fixed: `ai_chat` in `bin/akari` for Claude Code, `chat/*.md` for OpenCode, whose default agent may do everything. Keep the two alike. Neither may install packages: `akari hello install` is denied beside `akari ai` and `akari update`, and `AKARI_CHAT=1` makes `akari hello install` refuse even if a matcher misses a command with extra spaces or chained. `akari hello list` stays allowed. After a change, test that chained commands, redirects (`akari version > file`) and writes outside `themes`, `bars` and `looks` are refused, by both.
- `akari hello` opens `Hello.qml`; `akari hello list --json` gives groups, packages, installed state, `requiresMissing` and `multilib`; `akari hello install <id>...` accepts only ids from `extras.json`. Installs start the terminal detached with `setsid` and keep its PID and a random token in `$XDG_RUNTIME_DIR/akari-hello-install`; `Hello.qml` checks that file on open and on a 500 ms timer only while its window is open and an install is running, and confirms the PID's `/proc/<pid>/cmdline` contains the token, so a reused PID or a reboot does not look like an install. `hello-install` lives in the runtime directory, which is wiped at a restart. Installs close after success and wait for Enter on failure; `akari doctor` always waits. Missing app shortcuts whose command exactly matches an `extras.json` `command` notify and point to Akari Hello; other custom commands are left alone. Hints for missing `cava` (`bar.wave`) and `ddcutil` (`displays.ddc`) are added in `SetAuto.qml` from `Sys.hasCava`/`Sys.hasDdc`, naming the Akari Hello group (`Sound`, `Monitor brightness`) rather than the package; `Sys.checkTools()` checks them again when an install ends. "Get more" warns with "You have no browser yet. Pick one below." when `Sys.hasBrowser` finds no desktop entry with the `WebBrowser` category. Leave `akari-apps.service` check in `arch/hello.sh` for systems halfway through an old install.
- The dashboard panel was called `calendar` until December 2026. `Cfg.load()` renames it in saved shortcuts, and `panel calendar` still opens it.

- `Shots` takes every screenshot, through hyprshot, and holds the last one. hyprshot quits before it has saved, so the path comes through a pipe that outlives it. `FrameShot.qml` is the small preview, in the drawer `shot` of `Bar.qml`. `ShotCard.qml` shows it over a fullscreen window and on a screen without a bar. The drawer steps aside for a panel in its place: what it measures for that (`room`) is fixed, because its own size is gone while it is away. `shot/Editor.qml` is the editor, a window for each file in `Shots.drafts`. What it saves is `page`, grabbed at the picture's own size, so handles and frames stay out of `page`. Marks (`Mark.qml`) are in the picture's pixels. Pixelate and blur may only ever draw the coarse blocks, or what they hide can be read again. Replacing puts the original in the bin first.

- `InUse` says which apps use a microphone or a camera, `Downloads` which files a browser is downloading. Both are icons in `FrameStatus.qml` that take no room while nothing happens, with a small panel each (`inuse`, `downloads` in `Peeks.qml`). A microphone counts only when a real source is linked to an app, or cava and screen recorders would show. A shared screen is a video source in PipeWire too, so only nodes that call themselves a camera count. Cameras opened without PipeWire are found by their open file, and only on a PC with a camera. Browsers don't write down how big a file gets, so there is no percentage.
- `Web` makes websites into apps with Chromium's `--app`, and `services/web.sh` writes them. The entries `akari-site-*.desktop` are the only record, not `settings.json`; those without an `X-Akari-Site` line are never touched. The window class is worked out from the address and the profile (`classOf()`, checked against real windows of each browser in `known`), so the profile is always passed along. When the class changes, the site's rule in `win.rules` follows. Icons get a new file name for new content, because programs remember them by name. Firefox keeps an address bar in its own version of this, and Opera ignores `--app`.

## Themes, generated bars and skills
- `AppColours.qml` makes the colours for VS Code and Spotify, and `core/paint.sh` hands them over. VS Code gets a small extension, installed once (`~/.local/state/akari/apps/code` remembers it, so one the user removed stays out). `_watch` in its package.json makes VS Code read the theme again when the file changes. The theme is only selected when the user has none. Spotify goes through Spicetify, always with `-n`, so music never stops, and `theme.js` reads the colours again every 10 seconds. What Spicetify had before is kept in `apps/spotify` there.
- `Themes.all` holds the built-in themes and the user's own from `~/.config/akari/themes`. Read themes from there, never from `Schema.THEMES`.
- `Bars.all` holds only bars made by the akari-bar skill, from `~/.config/akari/bars`. They have their own page in Settings > Bar. The drawn bars of `Schema.PRESETS` stand in a block of their own there and never in `Bars.all`. `Bars.problems()` checks them against `Schema.js`, so a new bar setting works by itself.
- `Cfg.dress()` puts a layout on. What a layout changes beyond the usual settings is kept in `extra` and put back by the next layout.
- A layout's or generated bar's `form` (`bar.form`, checked by `Bars.formOf()` every time it is used) is up to six pieces. `bit()` in `Bar.qml` places them, `Liquid.qml` draws them in place of the frame's bar or the island. Another form waits until this one has flowed together (`reform()`). While something is open on the bar's edge, `fuse` goes to 1 and they become one plain bar, so panels never need to know about forms. `inset()` is where the logic says the frame ends, `drawn()` where it is drawn.
- `Lamp.qml` is Lamplight, the bar's glow (`look.lamp`). It rests still, brightens once and settles, and `liquid.frag` draws it. Glow and shadow together stay under 0.3, or Hyprland blurs behind them. Give a shader colours as a `vector4d` when it needs them undimmed: Qt multiplies a `color` by its opacity.
- `Cover.qml` has the accent colours of the album cover, under Theme's names. Pieces that show music use it, and the shared ones (`Pad`, `Swell`, `Split`, `Btn`, `Wave`) take it as `hue`. Text and surfaces stay with `Theme`, so everything stays readable.
- `LockFace.qml` is what the lock screen shows, `Lock.qml` its state and password check. After unlocking, `Lock.qml` shows a second `LockFace` (`ghost`) in a click-through window that fades while the letters fly to the bar. The session is open before that starts: never make unlocking wait for it. Quickshell gives no signal when `secure` becomes true.
- `ClockFace.qml` draws the clock styles of the wallpaper (`desk.clock`) and the lock screen (`lock.clock`). `sddm/Main.qml` has its own copy: change both.
- `wall.path` is the wallpaper of every screen, `wall.each` holds the ones screens have to themselves. Read with `Walls.of(screen name)` and write with `Walls.put(path, name)`, never `Cfg.set("wall.path")`: the main screen always has the common one, and the others have to keep theirs when it changes. Colours, lock and login screen follow `Walls.still`, the main screen's.
- `Walls.part` puts on the wallpaper for the time of day, once for each part, so one picked by hand stays until the next.
- `BarWave.qml` is the bar's music visualiser. It has a small window of its own, because movement in the bar's window redraws the whole screen. It exists only while music plays and nothing is open on the bar's edge, and it reads the bar's shape from `bits`, so it follows every form.
- `Cfg.plain()` picks a shape of the frame or the island and takes a layout's form off. Use it, not `Cfg.set("bar.style")`, wherever the user picks a shape.
- When a setting, widget or command changes, check that the skills still tell the truth. They get values from `akari describe`, but the bar widgets are listed in `skills/akari-bar/SKILL.md`.
- A skill's `name` has to match its folder. Claude Code calls it as `/name`, OpenCode as `@name`.
- QML's regular expressions don't know `\p{L}`: such a pattern never matches.
- `qs ipc call` takes an argument that starts with `[` apart. Put a space in front.

## The settings window
- It follows Caelestia's settings: sizes in points through `Say`, and only its own pieces (`SetRow`, `SetFlip`, `SetSlide`, `SetPick`, `SetLink`, ...). Don't use `Btn` or `Slide` in it.
- A new row in `Schema.js` shows up by itself when `Places.js` takes its whole group. A new group, or a row in a group that is split by `keys`, needs a line there, or nobody will ever see it.
- `when` on a row hides it unless a switch is on (`"island.media"`) or a setting has a value (`"bar.style=island"`). Give every row that only one bar shape uses the second kind.
- `when` also takes `a&b` (both) and `a|b` (either).
- The window is tall enough for the Bar page's picture, position, looks and their options (`tall()` in `Prefs.qml`): keep those in view. After a change to its size restart the shell, because a hot reload keeps the old one.
- The Bar page starts with a large picture of the bar (`SetStage.qml`, drawn by `stage.frag`), its position and the looks: the owner wants these on top. Pointing at a look shows it in the picture. Then come the widgets' settings, the links to its other pages and the widget board. The small pictures draw the bar in a clear colour, because a dark bar on a dark wallpaper can't be seen. A widget's settings are a page of their own, listed under "Widget settings" and opened by a click on the widget: a new one needs both, the link and a line in `WIDGETS` in `Places.js`. The owner wants that list on the page: don't hide it.
- `Cfg.wear()` puts on only a layout's look, `Cfg.furnish()` its widgets, `Cfg.preset()` both (the `akari` command). `Cfg.barLook` is the look the bar has now.
- `shell page <id>` takes new ids, the old ones (`OLD` in `Places.js`) and setting keys such as `bar.size`.

## The bar and its panels
- There is one frame around the screen, always, and every bar is a shape of it (January 2027, the owner's choice). `bar.shape` says where it bulges. `bar.style` `island` lets those bulges go of the frame (`afloat`, `lift`), so the island is a floating notch and Pills are floating tabs. Generated bars draw a form on top of these, see below. `Cfg.shape()` turns the names of removed shapes into these. Check them on all four edges after touching the bar.
- The frame has shapes of its own (`bar.shape`: full, tabs, ends, notch). Except for full it stays thin on the bar's edge and bulges around the widgets: always three bulges (`segs`), on top of each other where a shape has fewer, so every shape can morph into every other. `stage.plan` says where they go. They are part of the frame, not forms. `Schema.BAR_LOOKS` lists what `Cfg.plain()` takes.
- The dock is a drawer of the frame as well (`apps` in `Bar.qml`), on any edge. It steps aside for a panel that needs its place, and a window of its own keeps other windows clear of it. `Dock.qml` is only for screens without a bar.
- `Schema.BAR_LOOKS` are the looks of the frame, shown on the Bar page. The other `PRESETS` have a form, and are shown under "Ready-made" on the page for generated bars.
- An option that only some looks use goes in the group "Only for this look" with a `when`, which also takes `look=pills`. The Bar page links to it as "Options for ..." under the looks. Never show an option the bar on screen ignores.
- Looks of three parts get something in an empty middle when they are picked (`hollow()` and `fill()` in `Cfg.qml`). A shrunk island keeps `core`: the middle, or the first part that has widgets.
- `bar.rest` is the look on an empty workspace, off by default. `rested` in `Bar.qml` holds it, and `style` and `asked` are what the bar looks like now: use those there, not `c.style` and `c.shape`. Windows keep the space of the bar as set, so they never move with it.
- `edge` in `Bar.qml` follows `bar.edge` late: the bar sinks into the frame first (`turning`) and grows out of the new edge.
- To test without touching the running shell: a nested Hyprland with a `HOME` and D-Bus session of its own, and a headless output (`hyprctl output create headless`).
- The frame's sides can have sizes of their own (`bar.rims`): ask `rimAt(edge)`, and `insetAt(edge, x, y)` for how deep the frame is at one point.
- Panels open in drawers: each `Spill` in `Bar.qml` is one, `Liquid.qml` draws them and the frame as one surface with `liquid.frag` (rebuild the `.qsb` after changing it, the command is in the file), and `spill(name)` says which panel uses which. Panels without a drawer of their own share `popout`. The panels are the `Frame*.qml` files (`FrameDash` holds the tabs, `FrameSide` is the sidebar), and both shapes use them. `track()` opens and closes them as the pointer moves (`airy`). A status icon gets a `Tap`, which opens its panel on a click as well, because pointing can be off. A bar icon with a small panel gets a `Spot`; `track()` finds the one under the pointer by position, so don't give icons hover handlers of their own. `Peeks.qml` holds the small panels.
- Every panel comes from its own edge, whatever the bar looks like. One that opens under a bulge or an island (`hung`, `bulge` in `Spill.qml`) grows out of that and takes its shape along. With an island it then belongs to it (`adrift`) and stays clear of the frame: `liquid.frag` keeps what floats (`e`) apart from the frame (`d`) and joins the two only while the island lets go. On the bar's edge, a panel with no bar over it starts at the thin frame (`inn`). Opening by pointing at the island's widgets is off by default (`bar.islandHover`): the owner found it unusable on a small island. The frame's edges follow `bar.hover`.
- The frame's pointing and dragging follow Caelestia's rules, in `followFrame()` and `pull()`: `Spill.within()` is the zone, a drawer opened by a shortcut stays until it has been pointed at (`glance`), drags act while the button is down, and the power menu can stand beside the sidebar (`beside`). The thresholds are the `drawers.*` settings.
- `Corners.qml` is the hot corners, fed by the bar's own pointer tracking (`track()`), so they work on screens with a bar. Each visit acts once: past the thin frame the pointer can't be seen, so being gone for under 400 ms is still the same visit, and a click there cancels it. Near a corner with an action no drawer opens by pointing. The actions are those of the shortcuts, run by `Sys.action()`, without the ones for windows and special workspaces.
- A drawer on the bar's own edge shares its strip with the bar's icons: whichever is open keeps it (`owns`), and the drawer opens only after a short rest (`linger`). Test the bar on top with icons in its centre.
- During a drag the window's mask covers the screen and its keyboard focus must not change, or Hyprland stops reporting the pointer.
- When you test pointing, move a real (or virtual) pointer: Hyprland's `cursor.move` sends no motion inside a surface.
- The frame's panels follow Caelestia's measurements: `Say` sizes text in points, and `Pad`, `Split`, `Flip`, `Swell`, `Turn` and `Form` are its button, split button, switch, slider, progress arc and Material shapes (`Forms.js`). Don't mix them with `Btn`, `Slide` or `Ring` there.
- Lay bar items out with `Along`, never a `Grid` with a big column count: Qt adds a gap for the first empty column and everything sits off centre.
- `Lantern.qml` is Akari's own character, drawn in QML: `mood` is music, rest, sleep or bye. It replaced Caelestia's three pictures, so nothing in the repo is under the GPL any more. Keep it that way.
- Hot reload can fail with "X is not a type" after adding an inline `component`. Put it in its own file.
- `soft` panels (`shelf` while dragging) and `airy` ones must not take the keyboard or cover the screen.
- A bar that can show popups claims that in `Notifs.hosts`; `Toasts.qml` shows them only when nobody has.
- `Lock.qml`, `VideoWall.qml` and `Mirror.qml` need optional Qt or Quickshell modules, so they are only ever loaded by file name. The shell has to start without them.
- `Presets.qml` reads files from strangers. Keep commands, paths and personal things out of `keep`, and strings through `fits()`.
- To test without Hyprland: sway in an X window (`WLR_BACKENDS=x11`) runs the unmodified shell, lock screen and file dragging included.
- The launcher shows apps, never workspaces: the owner turned down a search pill with the workspace grid under it. The overview is its own panel.
