# akari-shell

A desktop shell for Arch Linux and Hyprland, written from scratch in QML for [Quickshell](https://quickshell.org). A live island that turns into whatever is going on, panels that grow out of the bar, widgets on the wallpaper, and a settings app for the whole system.

![The dashboard grown out of the live island](screenshots/dashboard.png)

| Launcher | Search |
|---|---|
| ![Launcher](screenshots/launcher.png) | ![Search results](screenshots/search.png) |

| A notification out of the bar | Sidebar |
|---|---|
| ![A notification growing out of the bar](screenshots/live-island.png) | ![Quick settings sidebar](screenshots/sidebar.png) |

| Frame shape with desktop widgets | Lock screen |
|---|---|
| ![Desktop widgets](screenshots/widgets.png) | ![Lock screen](screenshots/lock.png) |

| Performance | Displays |
|---|---|
| ![Performance](screenshots/performance.png) | ![Displays page](screenshots/settings-displays.png) |

| AI chat | AI usage |
|---|---|
| ![AI chat](screenshots/ai.png) | ![AI usage](screenshots/ai-usage.png) |

| Music with synced lyrics | Weather |
|---|---|
| ![Music with synced lyrics](screenshots/media.png) | ![Weather](screenshots/weather.png) |

| Wallpaper switcher with Wallhaven search | Capture menu |
|---|---|
| ![Wallpaper switcher with Wallhaven search](screenshots/wallpapers.png) | ![Capture menu](screenshots/capture.png) |

| Emoji | Keybinds |
|---|---|
| ![Emoji](screenshots/emoji.png) | ![Keybinds](screenshots/keybinds.png) |

| Wallpaper and style | Themes, bars and looks made by AI |
|---|---|
| ![Wallpaper and style](screenshots/settings-style.png) | ![Themes, bars and looks made by AI](screenshots/settings-ai.png) |

| Bar settings | Power menu |
|---|---|
| ![Bar settings](screenshots/settings-bar.png) | ![Power menu](screenshots/power-menu.png) |

One frame, and the bars it turns into. From the top: Frame, Tabs, Ends, Notch, Island and Pills, then three of the drawn ones: Neon Blades, Beads and Ticket.

![Bar layouts](screenshots/bar-layouts.png)

## Install

### A whole new system

Start the official [Arch ISO](https://archlinux.org/download) in UEFI mode, with Secure Boot off, connect to the internet, and run:

```bash
bash <(curl -L https://isleap9.github.io/akari)
```

That short link only loads [`install.sh`](install.sh) from this repo. It asks one thing at a time: keyboard, disk, time zone, language, account and encryption. Esc goes back, and long lists narrow as you type. At the end you see every answer, can change any of them, and it starts once you type the name of the disk. Then it runs by itself, with its progress on the screen, until you restart into the login screen.

- **Disk:** it uses the free space on a disk and leaves the rest alone, or erases the whole disk. To install beside Windows on one disk, first shrink its partition in Windows' Disk Management and leave at least 30 GB empty.
- **Boot menu:** Limine, set up as on CachyOS. Windows gets an entry if it is on any disk. If you add a system later, run `sudo limine-scan`.
- **Snapshots:** Btrfs with Snapper. Every pacman run makes one, and the boot menu can start them. `limine-snapper-restore` makes the one you started permanent.
- **Repositories:** Arch's own, plus CachyOS's as the last one, so it only gives packages that Arch doesn't have (the Limine tools and `yay`).
- **Akari Hello:** opens once after the first login. It has the optional apps, gaming, recording and screen text, sound, translation, dictation, clock behind the picture and monitor brightness tools, installed in a terminal when you choose them. Open it again from the app launcher, Settings > About or `akari hello`, or give it a shortcut in Settings > Shortcuts.
- **Also:** optional disk encryption, compressed swap in memory, and drivers for AMD, Intel and NVIDIA.

### On an Arch you already have

You need Quickshell 0.3 or newer and a Hyprland that uses Lua config (0.55 or newer).

```bash
git clone https://github.com/isleap9/akari-shell.git
cd akari-shell
./install.sh
```

The installer asks before it installs packages, downloads the fonts, links `shell/` to `~/.config/quickshell/akari`, backs up any `hyprland.lua` you already have, and sets up SDDM. Then put some pictures in `~/Pictures/Wallpapers` and restart.

It installs the desktop itself, including Thunar with its helpers for trash, drives, phones, shared folders, thumbnails and archives, the terminal editor micro, and offers the open NVIDIA driver if your card has none. Everything optional, from Chrome, VS Code, Discord, Spotify and Firefox to a photo viewer, video player, PDF reader and text editor, Steam and what games need, the equaliser, screen recording, text and QR reading, translation, monitor brightness and the music visualiser, lives in Akari Hello. Run `akari hello`, or open Settings > About; pick what you want and it installs in a terminal. Some picks come from the AUR, so Akari Hello can offer to install `yay` if it is missing.

To update, run `git pull`. The shell reloads by itself. Run `./install.sh` again if the login screen changed.

## What it does

- **Lamplight:** a soft glow around the bar that brightens for notifications, open panels and new songs. While music plays it has the colour of the album cover. It can follow the day: pale at noon, orange at sunset, low at night
- **Wallpapers by time of day:** one each for morning, day, evening and night, and the colours follow
- **Clock styles:** two shapes, stacked numbers, one line, hands, outlined, very thin, in words or filling up through the hour, on the wallpaper, lock and login screens. After unlocking, the letters of your password gather into one shape and fly to the bar
- **Dashboard:** weather, calendar and music; CPU, GPU, memory and network graphs with a process list; synced lyrics with a visualiser
- **Capture:** screenshots with a small preview to drag into an app, and an editor to crop, draw, write and hide things; screen recording, text and QR codes from anywhere on the screen
- **Live island:** a bar widget with the time, with the song, focus timer or recording beside it. Volume, brightness and other changes take it over for a moment, and notifications open it, buttons included.
- **Bar:** one frame around the screen that morphs into every bar: the whole edge, tabs, two ends, a notch, or an island and pills that let go of it like a drop. On any edge, with the frame as thick or thin as you like, each side by itself. The widgets can sit on pills, on nothing, or only the main ones on pills. On an empty workspace it can take another look by itself. Panels and the dock grow out of it as one shape. A music visualiser can play in it or out of it. Switch ready-made layouts (Frame, Tabs, Ends, Notch, Island, Pills, Neon Blades, Beads, Ticket, Cockpit) or drag widgets around in Settings > Bar.
- **Wallpaper depth:** the wallpaper can slide a little between workspaces, and the clock can stand behind the person or character on it. The second needs "Clock behind the picture" from Akari Hello and a model (180 MB, downloaded once). Your pictures stay on your PC. In Settings > Wallpaper and Settings > Desktop widgets.
- **Rain and snow:** on the wallpaper when it really rains or snows, or always. Only on an empty workspace, and off until you choose it in Settings > Wallpaper.
- **Large lyrics:** the line being sung fills the wallpaper, as a second style beside the small ones. In Settings > Desktop widgets.
- **Desktop widgets:** clock, weather, music, system, calendar, to-do, notes, visualiser, lyrics and a picture. Right click the wallpaper to move and resize them.
- **Lock screen:** its own, with your picture, music and one shape for each letter you type. Lock with Super + Shift + L, the power menu, or by being away. Hyprlock is the fallback, and can be chosen instead.
- **Authentication prompts:** polkit requests are drawn by the shell, with the same shapes, colours and blurred backdrop as the lock screen.
- **In use:** the bar shows when an app uses your microphone or camera, and when your browser downloads something. Point at the icon for which app, or how much and how fast.
- **Notifications per app:** show them, keep them out of the popups, always show them even in a game, or block them. In Settings > Notifications, or on an unfolded notification.
- **Hot corners:** rest the pointer in a corner of the screen to open the overview, the launcher, a screenshot and so on. Off until you choose something in Settings > Pointing & corners.
- **Rules per app:** let an app open floating, maximised, on a certain workspace or screen, see-through, or hidden from screen sharing. In Settings > Windows > Rules per app.
- **Websites as apps:** give a name and an address, and the site opens in a window of its own, without tabs or an address bar. It gets its own icon, and works in the launcher, the dock, shortcuts and the rules per app. In Settings > Apps > Websites as apps. It takes Chrome, Chromium, Brave, Edge, Vivaldi or Helium.
- **Several outputs at once:** play through speakers and a headset together, each with its own volume and one for all. In the sound panel, or in Settings > Sound.
- **Dictation:** hold a shortcut and talk, or press it to start and again to stop, and the text is typed into the window you are in. The bar shows that it listens. [whisper.cpp](https://github.com/ggml-org/whisper.cpp) does it on your PC, in the language you speak, and nothing goes online apart from downloading the model once (574 MB). It wants a graphics card. Get "Dictation" in Akari Hello, then the model and a shortcut in Settings > Sound > Dictation.
- **File shelf:** drag files onto the bar and drag them out later.
- **Notifications:** grouped by app, with a history. One with a verification code has a button that copies just the code.
- **A wallpaper for each screen:** choose all screens or one at the top of the wallpaper switcher. Colours, lock and login screen follow the main screen.
- **Video wallpapers:** they pause in fullscreen and game mode. Colours come from one frame.
- **Saved looks:** save a look, share the file, load someone else's. Personal things stay out of it.
- **Also new:** an equaliser (EasyEffects), notes on calendar days, translating from the search (`@it good morning`), finding out what song is playing, and a webcam mirror.
- **AI chat:** a tab of the dashboard, with a button in the quick toggles. Switch between Claude Code, OpenCode and Ollama or any OpenAI-style server. Type `/` for commands: models, effort, earlier chats, a part of your screen, themes and bars, and more. Ctrl+V adds a copied picture. The first two can also change the desktop with the `akari` command and make themes, bars and looks. Everything else is refused, or you continue in a terminal and approve it there. Settings > AI limits them to talking.
- **Updates:** a bar widget with how many updates are waiting, from Arch, the AUR and Akari itself. Click it to install them, right-click it for the list and a new check. Settings > Bar > Updates icon can hide it while there are none. `akari update` updates only Akari, and never touches changes of your own.
- **AI usage:** a bar widget with how much of your Claude Code and OpenCode plans is used. Point at it for every limit and when it starts over.
- **AI:** ask Claude Code or OpenCode for a theme, a bar, a whole look or any other change, from Settings > AI or a terminal. See [Skills](#skills-for-claude-code-and-opencode).
- **Launcher:** Super + Space. It grows out of the bar with your apps, most used first or sorted by name, with groups for games, code and so on. Type to find apps, open windows, shell actions and settings, or to do sums, or search the web with the engine you pick. The chosen result shows up close with the app's own shortcuts. `>` runs a command, `;` is clipboard history with pictures, and picking one pastes it into the window you were in, Shift + Enter only copies (Ctrl + S keeps one as a favourite, Ctrl + Delete forgets it, Tab filters), `:` is emoji, `@` translates. Change its hero image (your wallpaper or a picture of your own), grid, names, order, groups, search sources, tools, hidden apps and bar icon in Settings > Launcher and Settings > Bar > Launcher button.
- **Overview:** Super + Tab. The workspaces you're using and one empty one. Click to go there, drag a window to move it, middle click to close it.
- **Spaces for Discord and Spotify:** a shortcut slides the app in over your windows, and out again. It starts the app if it isn't running. Super + D and Super + M by default. While a shortcut uses a space, that app always opens in it. Setups from before this have to pick "Discord space" or "Spotify space" themselves, in Settings > Shortcuts.
- **Sidebar:** Super + X. Volume, quick toggles, notifications, calendar, to-do list and a focus timer. It can be a smaller panel instead.
- **Settings:** a card for every page, in five groups: the look, the bar and its panels, apps and windows, devices, and the system. The names pages had before still work with `akari settings`.
- **Akari Hello:** a welcome window with your main shortcuts, optional packages and links to make the desktop yours, plus doctor, all keybinds and the project page. It opens once on a new install and any time with `akari hello`.
- **Colours:** Material 3 dynamic schemes from your wallpaper, from one accent, or a ready-made theme. The palette styles are tonal spot, vibrant, expressive, fidelity, content, neutral, monochrome, rainbow and fruit salad. The wallpaper picks one, and dark or light, unless you choose them yourself. GTK apps, Thunar, Kitty, fish, btop, cava, VS Code, Hyprland and the lock screen follow, and the full palette is written to `~/.local/state/akari/colors.json`. Thunar also follows the Opacity setting. Reopen Thunar to see new colours and transparency.
- **Spotify in your colours:** turn on "Spotify too" in Settings > Colours & style. It needs [Spicetify](https://spicetify.app), already set up. Turning it off brings your earlier Spicetify theme back.
- **Look:** Material 3 Expressive, with ideas from [end-4](https://github.com/end-4/dots-hyprland), [Caelestia](https://github.com/caelestia-dots/shell), [end4-pC](https://github.com/pctrade/end4-pC), [Ambxst](https://github.com/Axenide/Ambxst), [iNiR](https://github.com/snowarch/iNiR) and [Tide Island](https://github.com/enhaoswen/Tide-island) (all code here is original): tonal colours, ripples, shaped icons and springy motion. Shapes, ripples and bounce can be changed in Settings > Colours & style > Shapes & motion, colourful widgets in Settings > Bar.
- **Terminal:** a pill prompt for fish with folder, git branch and how long the last command took, and Kitty with a beam cursor that leaves a trail. A new terminal opens with your system at a glance through [fastfetch](https://github.com/fastfetch-cli/fastfetch), with the Arch preset by [LierB](https://github.com/LierB/fastfetch).
- **Also:** a dock, notification popups, a volume display, wallpaper transitions, night light, idle and lock.

## Shortcuts

All of these can be changed in Settings > Shortcuts.

| Keys | Action |
|---|---|
| Super + Space | Launcher |
| Super + X, N or Alt + Space | Quick settings and notifications |
| Super + A | Dashboard |
| Super + Tab | Workspace overview |
| Super + Comma | Settings |
| Super + P | Power menu |
| Super + T, B, C | Kitty, Chrome, VS Code |
| Super + D, M | Discord and Spotify, each in a space of its own |
| Super + E | Files |
| Super + Q, W, F, Shift + F | Close, float, maximise, fullscreen |
| Super + J, L, I, K | Focus left, right, up, down |
| Super + S | Scratchpad |
| Super + Shift + S, V | Screenshot an area, capture menu |
| Super + V, Shift + C | Clipboard history and favourites |
| Super + Period | Emoji |
| Super + Shift + W, T | Wallpaper, theme |
| Super + Shift + P | Pick a colour |
| Super + Shift + L | Lock |
| Super + R | Restart the shell |
| Super + Slash | All keybinds |
| Super + G | Game bar |
| Super + Shift + A | Assistant |
| Super + Shift + M | Lyrics and media |
| Ctrl + Shift + Escape | Performance |
| Super + Shift + D | File shelf |
| Super + Shift + Space | Translate |
| Super + Shift + R, Alt + R | Record the screen, record an area |
| Print, Super + Alt + S | Screenshot a screen, a window |
| Super + Shift + X, Q | Copy text from the screen, read a QR code |
| Super + Alt + W | Next wallpaper |
| Super + Alt + D | Arrange desktop widgets |
| Super + Alt + M | Mirror |

Workspaces (Super with 1 to 0, Shift to move a window there), mouse binds, brightness and media keys are in `~/.config/hypr/modules/`.

## Skills for Claude Code and OpenCode

Four skills teach both how this shell works. Turn them on in Settings > AI, or with `akari skills install`. That links them into `~/.claude/skills`, which both programs read.

| Skill | What it does | From a terminal |
|---|---|---|
| `akari-theme` | Makes a colour theme and checks that it is readable | `akari ai theme foggy pine forest` |
| `akari-bar` | Draws a new bar from a description: split, slanted, notched, melting, glowing. It shows up in Settings > Bar > More bars | `akari ai bar neon blades` |
| `akari-look` | Bar, shapes, fonts, motion and colours together, saved as a look | `akari ai look calm and square` |
| `akari` | Changes, explains and fixes anything else | `akari ai ask hide the dock` |

Inside a session, type `/akari-theme` in Claude Code or `@akari-theme` in OpenCode. Settings > AI also chooses which of the two is asked.

## Login screen

![The login screen](screenshots/login.png)

The installer makes SDDM the login manager, with a theme that looks like the lock screen and follows your colours, wallpaper and picture. With more than one screen it is on the largest. Change it in Settings > Lock & login, where you can also preview it. SDDM can't read your home folder, so the shell copies the colours, the wallpaper and your picture (`~/.face`) to `/var/lib/akari`.

To go back to another one, for example greetd: `sudo systemctl enable --force greetd`.

## Files it writes

| File | What's in it |
|---|---|
| `~/.config/akari/settings.json` | Your settings. You can edit it by hand and changes show up live |
| `~/.config/hypr/akari.lua`, `akari/` | Written by the settings: `monitors`, `pointer`, `look`, `input`, `animations`, `rules`, `spaces`, `binds` and `autostart`. Loaded by `hyprland.lua` |
| `~/.config/hypr/hyprland.lua`, `modules/`, `custom.lua` | Copied once by the installer, then yours. `hyprland.lua` only loads the others, one line each |
| `~/.config/akari/hypridle.conf`, `hyprlock.conf` | Idle and lock screen |
| `~/.config/akari/looks/` | Looks you saved |
| `~/.config/akari/themes/`, `bars/` | Themes and generated bars, one JSON file each |
| `~/.claude/skills/akari*` | Links to the skills in this repo, once you turn them on |
| `~/.config/akari/ai.key` | You make this one, only if your assistant's server needs a key |
| `~/.local/state/akari/notifications.json` | Notification history, readable only by you |
| `~/.local/state/akari/colors.json` | The full Material palette, for your own templates and scripts |
| `~/.local/state/akari/hello` | The first-start marker for Akari Hello, removed once the window has been shown |
| `$XDG_RUNTIME_DIR/akari-hello-install` | The running Akari Hello install's PID and token, only while an install is running |
| `~/.local/share/easyeffects/output/akari.json` | The equaliser, once you turn it on |
| `~/.config/fontconfig/conf.d/99-akari.conf` | Fonts |
| `/var/lib/akari/` | Colours, wallpaper and your picture for the login screen |
| `~/.config/gtk-3.0/settings.ini` | Dark or light for older GTK apps. They only get the shell's full colours with `adw-gtk-theme` installed |
| `~/.config/gtk-3.0/akari.css`, `gtk-4.0/akari.css`, `kitty/akari.conf` | App colours, and Thunar's cards and see-through background |
| `~/.config/gtk-3.0/bookmarks` | Thunar's sidebar. The standard folders are added once, when it is missing or empty |
| `~/.config/fish/akari.fish`, `kitty/akari-look.conf` | Links to the prompt and the Kitty look in this repo. Loaded from `config.fish` and `kitty.conf` |
| `~/.config/fastfetch/config.jsonc` | Link to the fastfetch look in this repo, unless you have your own |
| `~/.config/btop/themes/akari.theme`, `cava/themes/akari` | Colours for btop and cava. Selected in their configs unless you already chose a theme |
| `~/.local/bin/xdg-terminal-exec` | Link to a helper that opens terminal apps in your chosen terminal, unless you already have one |
| `~/.local/bin/akari` | Link to the command line tool: `akari help` |
| `~/.config/fish/completions/akari.fish` | Link to fish completions for `akari`, when you use fish |
| `~/.local/share/color-schemes/Akari.colors` | Colours for KDE apps. Selected in `~/.config/kdeglobals` unless you already chose a scheme |

Put your own Hyprland lines in `~/.config/hypr/custom.lua`. It is loaded last, so they win over the settings app. If your `hyprland.lua` is still one file, the bottom of that works too.

## Changing it

Everything is in `shell/`, and saving a file reloads the shell.

- **A new setting:** add one line to `shell/core/Schema.js`. It gets a row in Settings, is saved, and is readable as `Cfg.o.<key>`.
- **A bar widget:** write a component in `Mod.qml`, add it to `parts`, and list it in `MODULES` in `Schema.js`.
- **A panel:** write a component in `PanelContent.qml` and add it to `parts`.
- **A theme:** put a JSON file in `~/.config/akari/themes/` ([an example](skills/akari-theme/SKILL.md)), check it with `akari theme check <name>` and put it on with `akari theme <name>`. Built-in ones are lines in `THEMES` in `Schema.js`.
- **From a terminal or script:** `akari panel launcher`, `akari set bar.style island`, `akari get bar.style`, `akari keys bar`, `akari describe bar.`, `akari looks save Evening`, `akari restart`, or `akari help` for everything. It wraps the shell's IPC, also available raw as `qs -c akari ipc call shell panel launcher`, `qs -c akari ipc call shell tray cachy-update`, or `qs -c akari ipc call shell set bar.style island`.

## Something's wrong

Run `qs -c akari kill; qs -c akari` in a terminal and read what it prints.

If the shell stops while the screen is locked, the screen stays covered on purpose. Press Ctrl + Alt + F3, log in, run `hyprctl --instance 0 dispatch 'hl.dsp.exec_cmd("hyprlock")'`, go back with Ctrl + Alt + F1 (or F2) and unlock there.

The previous shell is on the [`backup/old-shell`](https://github.com/isleap9/akari-shell/tree/backup/old-shell) branch.

## License

[MIT](LICENSE).
