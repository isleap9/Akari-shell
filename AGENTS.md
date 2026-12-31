# isleap-shell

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

- `shell/shell.qml`: entry point and IPC. `shell/` is flat, so every file sees every type.
- `Schema.js`: every setting, its default and its label, plus themes, widgets and shortcut actions. Start here.
- `Cfg.qml`: the settings store. Read `Cfg.o.bar.size`, write `Cfg.set("bar.size", 52)`.
- `Theme.qml`: colours, type, motion. `Sys.qml`: applies settings to the system and writes `~/.config/hypr/akari.lua`.
- `Bar.qml`: the bar's shapes and the panel that grows from it. `Mod.qml`: bar widgets. `PanelContent.qml`: panels.
- `Launcher.qml` and `Spaces.qml`: search and the workspace overview. `Sidebar.qml`: quick settings. `DeskClock.qml`: the wallpaper clock.
- `Prefs.qml`: the settings window. `Places.js`: which page shows which setting, and where the old page ids went. `Set*.qml`: its pieces, with the custom blocks listed in `SetParts.qml`.
- `sddm/`: the login screen theme, copied to `/usr/share/sddm/themes/akari`. `Sys.writeLogin()` feeds it through `/var/lib/akari`.
- `hypr/hyprland.lua`: copied once to `~/.config/hypr` by `install.sh`.

## Conventions

- The look is Material 3 Expressive. Use the shared pieces: `Btn`, `Slide`, `Seg`, `Field`, `Wave`, `MShape`, `Ripple`, and `Move` for motion.
- Surfaces go `bg`, `low`, `card`, `high`, `ctl`. Coloured fills come in pairs from `Theme`: `primaryC` with `primaryInk`, `secondC` with `secondInk`, `thirdC` with `thirdInk`, `badC` with `badInk`, `accent` with `ink`.
- Set text weight with `Txt { weight: ... }`, not `font.weight`.
- Nothing may animate forever while every panel is closed. The bar window covers the screen, so it would redraw constantly, also during games.
- Text in the bar that changes often needs a fixed width, or the bar re-centres, and redraws, on every change.
- A `Shape` used as a mask has to be visible, or Qt never draws it.
- Hyprland config is Lua: comments are `--`, and dispatchers are `hl.dsp.*`.
- Take every colour from `Theme` and every duration from `Theme.ms()`, so themes and the animation setting always apply.
- Don't name a property `onSomething` with a capital after `on`: QML treats it as a signal handler.
- `mask` regions must not depend on items under a moving `transform`; use plain numbers, as `Bar.qml` does.

## Services added for the dashboard
- `Weather`, `Lyrics`, `Cava`, `Perf`, `Bright`, `Recorder` and `Updates` are singletons without any looks, so a restyle never touches them.
- `Perf.users`, `Cava.users` and `Lyrics.wants` switch the work on. Whatever shows them raises the count and lowers it again, so nothing runs while panels are closed.
- The dashboard panel is still called `calendar`, because saved shortcuts use that name.

## The settings window
- It follows Caelestia's settings: sizes in points through `Say`, and only its own pieces (`SetRow`, `SetFlip`, `SetSlide`, `SetPick`, `SetLink`, ...). Don't use `Btn`, `Slide` or `Seg` in it.
- A new row in `Schema.js` shows up by itself when `Places.js` takes its whole group. A new group, or a row in a group that is split by `keys`, needs a line there, or nobody will ever see it.
- `shell page <id>` takes new ids, the old ones (`OLD` in `Places.js`) and setting keys such as `bar.size`.

## The bar and its panels
- `Bar.qml` opens panels in one of three ways: `merges` (the pressed piece grows, `box.host` says which), `flush` (pours out of the edge, with `Join` corners) or floating. Check all three, on all four edges, after touching `box`.
- The frame shape has its own drawers instead: each `Spill` in `Bar.qml` is one, `Liquid.qml` draws them and the frame as one surface with `liquid.frag` (rebuild the `.qsb` after changing it, the command is in the file), and `spill(name)` says which panel uses which. Panels without a drawer of their own share `popout`. The frame has its own looks for the shared panels (every `Frame*.qml`: `FrameDash` holds the tabs, `FrameSide` is the sidebar); the other shapes keep `Dash`, `Choices`, `Tiles` and `Notif`. `track()` opens and closes them as the pointer moves (`airy`). A bar icon with a small panel gets a `Spot`; `track()` finds the one under the pointer by position, so don't give icons hover handlers of their own. `Peeks.qml` holds the small panels.
- The island shape (`pod` in `Bar.qml`) uses the frame's drawers, panels and hover logic, so `framed` is true for it too; use `ringed` for what only the frame has. Opening by pointing is off for it by default (`bar.islandHover`): the owner found it unusable on a small island. Every drawer comes out of the island on the bar's own edge. A panel wider than the island (`over` in `Spill.qml`) starts as the island's exact shape and takes it along, a smaller one pours out underneath. `liquid.frag` only melts surfaces that meet at an angle there, because the island and its drawers share edges. It shows one thing at a time: a panel, notifications or the levels. It is as long as what it shows (`stretch`), with its widgets spread over that, and `held` keeps that length while you point from one panel to the next, or the icons would slide away from the pointer. Test it with the Island preset on a big screen, where it is much narrower than the panels. With `bar.join` off it uses the floating `box`.
- When you test pointing, move a real (or virtual) pointer: Hyprland's `cursor.move` sends no motion inside a surface.
- The frame's panels follow Caelestia's measurements: `Say` sizes text in points, and `Pad`, `Split`, `Flip`, `Swell`, `Turn` and `Form` are its button, split button, switch, slider, progress arc and Material shapes (`Forms.js`). Don't mix them with `Btn`, `Slide` or `Ring` there.
- Lay bar items out with `Along`, never a `Grid` with a big column count: Qt adds a gap for the first empty column and everything sits off centre.
- `shell/art` holds the three pictures the owner asked to take from Caelestia (GPL-3.0). Its code still isn't copied.
- Hot reload can fail with "X is not a type" after adding an inline `component`. Put it in its own file.
- `passive` panels (`notice`, and `shelf` while dragging) must not take the keyboard or cover the screen.
- A bar whose island can show popups claims that in `Notifs.hosts`; `Toasts.qml` shows them only when nobody has.
- `Lock.qml`, `VideoWall.qml` and `Mirror.qml` need optional Qt or Quickshell modules, so they are only ever loaded by file name. The shell has to start without them.
- `Presets.qml` reads files from strangers. Keep commands, paths and personal things out of `keep`, and strings through `fits()`.
- To test without Hyprland: sway in an X window (`WLR_BACKENDS=x11`) runs the unmodified shell, lock screen and file dragging included.
- The launcher shows apps, never workspaces: the owner turned down a search pill with the workspace grid under it. The overview is its own panel. On a live bar `overBar` gives the island's row to the search field.
