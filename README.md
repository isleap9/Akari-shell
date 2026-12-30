# isleap-shell

A desktop shell for Arch Linux and Hyprland, written from scratch in QML for [Quickshell](https://quickshell.org). One bar that can be a regular bar or an island, and a settings app for the whole system.

![The bar as an island, open on quick settings](screenshots/island.png)

| Floating bar | Left bar, widened into the launcher |
|---|---|
| ![Floating bar with quick settings](screenshots/floating.png) | ![Left bar with the launcher](screenshots/left.png) |

| Displays | Bar |
|---|---|
| ![Displays page](screenshots/settings-displays.png) | ![Bar page](screenshots/settings-bar.png) |

## Install

You need Quickshell 0.3 or newer and a Hyprland that uses Lua config (0.55 or newer).

```bash
git clone https://github.com/isleap9/isleap-shell.git
cd isleap-shell
./install.sh
```

The installer asks before it installs packages, downloads the fonts, links `shell/` to `~/.config/quickshell/akari`, and backs up any `hyprland.lua` you already have. Then put some pictures in `~/Pictures/Wallpapers` and log in to Hyprland.

To update, run `git pull`. The shell reloads by itself.

## What it does

- **Bar:** full, floating, split or island, on any edge, and it animates between them. Drag widgets between the start, middle and end in Settings.
- **Panels:** launcher (apps, sums, commands), quick settings with notifications, calendar, media and power. On an island they grow out of the bar. On the left or right edge, the bar widens into them.
- **Settings:** network, Bluetooth, displays, sound, mouse and pointer, keyboard and shortcuts, fonts, appearance, wallpaper, bar, dock, notifications, windows, power, default apps, date and time.
- **Colours:** from your wallpaper, from one accent, or a ready-made theme. GTK apps, Kitty, Hyprland and the lock screen follow.
- **Also:** a dock, notification popups, a volume display, wallpaper transitions, night light, idle and lock.

## Shortcuts

All of these can be changed in Settings > Keyboard.

| Keys | Action |
|---|---|
| Super + Space | Launcher |
| Super + A | Quick settings |
| Super + I | Settings |
| Super + N | Next bar shape |
| Super + W | Next wallpaper |
| Super + Return, E, B | Terminal, files, browser |
| Super + Q, F, V | Close, fullscreen, float |
| Super + L | Lock |
| Super + Escape | Power menu |
| Super + Shift + S, Print | Screenshot an area, everything |

These are set in `hyprland.lua`: Super with arrows moves focus, Super with 1 to 0 switches workspace, adding Shift moves the window, and Super + Ctrl + R restarts the shell.

## Files it writes

| File | What's in it |
|---|---|
| `~/.config/akari/settings.json` | Your settings. You can edit it by hand and changes show up live |
| `~/.config/hypr/akari.lua` | Screens, input, look and shortcuts. Loaded by `hyprland.lua` |
| `~/.config/akari/hypridle.conf`, `hyprlock.conf` | Idle and lock screen |
| `~/.config/fontconfig/conf.d/99-akari.conf` | Fonts |
| `~/.config/gtk-3.0/akari.css`, `gtk-4.0/akari.css`, `kitty/akari.conf` | App colours |

Put your own Hyprland lines at the bottom of `~/.config/hypr/hyprland.lua`. They win over the settings app.

## Changing it

Everything is in `shell/`, and saving a file reloads the shell.

- **A new setting:** add one line to `shell/Schema.js`. It gets a row in Settings, is saved, and is readable as `Cfg.o.<key>`.
- **A bar widget:** write a component in `Mod.qml`, add it to `parts`, and list it in `MODULES` in `Schema.js`.
- **A panel:** write a component in `PanelContent.qml` and add it to `parts`.
- **A theme:** add a line to `THEMES` in `Schema.js`.
- **From a script:** `qs -c akari ipc call shell panel launcher`, or `qs -c akari ipc call shell set bar.style island`.

## Something's wrong

Run `qs -c akari kill; qs -c akari` in a terminal and read what it prints.

The previous shell is on the [`backup/old-shell`](https://github.com/isleap9/isleap-shell/tree/backup/old-shell) branch.
