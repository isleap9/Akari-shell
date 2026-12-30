# isleap-shell

A Quickshell (QML) desktop shell for Arch Linux and Hyprland. It is its own design: don't copy code or layouts from other dotfiles, or from the `backup/old-shell` branch.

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
- `Prefs.qml`: the settings window. `Heroes.qml`: custom blocks on settings pages.
- `sddm/`: the login screen theme, copied to `/usr/share/sddm/themes/akari`. `Sys.writeLogin()` feeds it through `/var/lib/akari`.
- `hypr/hyprland.lua`: copied once to `~/.config/hypr` by `install.sh`.

## Conventions

- The look is Material 3 Expressive. Use the shared pieces: `Btn`, `Toggle`, `Slide`, `Seg`, `Pick`, `Field`, `Wave`, `MShape`, `Ripple`, and `Move` for motion.
- Surfaces go `bg`, `low`, `card`, `high`, `ctl`. Coloured fills come in pairs from `Theme`: `primaryC` with `primaryInk`, `secondC` with `secondInk`, `thirdC` with `thirdInk`, `badC` with `badInk`, `accent` with `ink`.
- Set text weight with `Txt { weight: ... }`, not `font.weight`.
- Nothing may animate forever while every panel is closed. The bar window covers the screen, so it would redraw constantly, also during games.
- A `Shape` used as a mask has to be visible, or Qt never draws it.
- Hyprland config is Lua: comments are `--`, and dispatchers are `hl.dsp.*`.
- Take every colour from `Theme` and every duration from `Theme.ms()`, so themes and the animation setting always apply.
- Don't name a property `onSomething` with a capital after `on`: QML treats it as a signal handler.
- `mask` regions must not depend on items under a moving `transform`; use plain numbers, as `Bar.qml` does.
