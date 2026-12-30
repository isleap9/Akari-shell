# isleap-shell

A desktop shell for Arch Linux and Hyprland, written from scratch in QML for [Quickshell](https://quickshell.org). One bar that can be a regular bar or an island, and a settings app for the whole system.

![The bar as an island, open on quick settings](screenshots/island.png)

| Media | Bar on the left |
|---|---|
| ![Media panel](screenshots/media.png) | ![Bar on the left edge](screenshots/left.png) |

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

The installer asks before it installs packages, downloads the fonts, links `shell/` to `~/.config/quickshell/akari`, backs up any `hyprland.lua` you already have, and sets up SDDM. Then put some pictures in `~/Pictures/Wallpapers` and restart.

To update, run `git pull`. The shell reloads by itself. Run `./install.sh` again if the login screen changed.

## What it does

- **Bar:** full, floating, split or island, on any edge, and it animates between them. Drag widgets between the start, middle and end in Settings.
- **Panels:** launcher (apps, sums, commands), quick settings with notifications, calendar, media, workspace overview, capture, clipboard history, emoji and power. On an island they grow out of the bar. On the left or right edge, the bar widens into them.
- **Settings:** network, Bluetooth, displays, sound, mouse and pointer, keyboard, keybinds, fonts, appearance, wallpaper, login screen, bar, dock, notifications, windows, power, default apps, date and time.
<<<<<<< HEAD
- **Colours:** from your wallpaper, from one accent, or a ready-made theme. GTK apps, Dolphin, Kitty, fish, Hyprland and the lock screen follow. Reopen Dolphin to see new colours.
- **Terminal:** a pill prompt for fish with folder, git branch and how long the last command took, and Kitty with a beam cursor that leaves a trail.
=======
- **Colours:** from your wallpaper, from one accent, or a ready-made theme. GTK apps, Dolphin, Kitty, Hyprland and the lock screen follow. Reopen Dolphin to see new colours.
- **Look:** Material 3 Expressive: tonal colours, ripples, shaped icons and springy motion. Shapes, ripples, colourful widgets and bounce can be changed in Settings > Appearance.
>>>>>>> 3696856ed32e06405a31c8dc03fbb5fe21ea523c
- **Also:** a dock, notification popups, a volume display, wallpaper transitions, night light, idle and lock.

## Shortcuts

All of these can be changed in Settings > Keybinds.

| Keys | Action |
|---|---|
| Super + Space | Launcher |
| Super + X, N or Alt + Space | Quick settings and notifications |
| Super + A | Calendar |
| Super + Tab | Workspace overview |
| Super + Comma | Settings |
| Super + P | Power menu |
| Super + T, B, C, D, M | Kitty, Chrome, VS Code, Discord, Spotify |
| Super + E, Alt + E | Files, Dolphin |
| Super + Q, W, F, Shift + F | Close, float, maximise, fullscreen |
| Super + J, L, I, K | Focus left, right, up, down |
| Super + S | Scratchpad |
| Super + Shift + S, V | Screenshot an area, capture menu |
| Super + Shift + C, Period | Clipboard history, emoji |
| Super + Shift + W, T | Wallpaper, theme |
| Super + Shift + P | Pick a colour |
| Super + Shift + L | Lock |
| Super + R | Restart the shell |

Workspaces (Super with 1 to 0, Shift to move a window there), mouse binds, brightness and media keys are in `hyprland.lua`.

## Login screen

![The login screen](screenshots/login.png)

The installer makes SDDM the login manager, with a theme that follows your colours and wallpaper. Change it in Settings > Login screen, where you can also preview it. SDDM can't read your home folder, so the shell copies the colours and wallpaper to `/var/lib/akari`.

To go back to another one, for example greetd: `sudo systemctl enable --force greetd`.

## Files it writes

| File | What's in it |
|---|---|
| `~/.config/akari/settings.json` | Your settings. You can edit it by hand and changes show up live |
| `~/.config/hypr/akari.lua` | Screens, input, look and shortcuts. Loaded by `hyprland.lua` |
| `~/.config/akari/hypridle.conf`, `hyprlock.conf` | Idle and lock screen |
| `~/.config/fontconfig/conf.d/99-akari.conf` | Fonts |
| `/var/lib/akari/` | Colours and wallpaper for the login screen |
| `~/.config/gtk-3.0/akari.css`, `gtk-4.0/akari.css`, `kitty/akari.conf` | App colours |
| `~/.config/fish/akari.fish`, `kitty/akari-look.conf` | Links to the prompt and the Kitty look in this repo. Loaded from `config.fish` and `kitty.conf` |
| `~/.local/share/color-schemes/Akari.colors` | Colours for Dolphin and other KDE apps. Selected in `~/.config/kdeglobals` unless you already chose a scheme |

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
