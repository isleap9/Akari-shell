---
name: akari
description: Change, explain or fix the user's Akari desktop shell (Quickshell on Hyprland, Arch Linux) - bar, dock, launcher, panels, desktop widgets, notifications, wallpaper, sound, dictation, websites as apps, shortcuts, screens, windows, idle and lock. Use when the user asks to change how their desktop behaves, mentions akari, ~/.config/akari or ~/.config/hypr, or something in the shell doesn't work. Not for working on the akari-shell source code itself. For new colours use akari-theme, for a new bar akari-bar, for a whole restyle akari-look.
---

# Look after the Akari shell

The `akari` command controls the running shell. Prefer it to editing files: changes show at once and are saved.

```bash
akari describe bar.          # what the settings are, their allowed values and what they are now
akari get dock.size          # read one
akari set dock.hide true     # change one
akari toggle desk.on         # flip a switch
akari settings bar           # open that page of Settings for the user
akari hello                  # open Akari Hello
akari hello list --json      # optional groups, packages and what is installed
akari hello install <id>...  # install chosen groups or packages in a terminal
akari help                   # everything else
```

Find the right setting with `akari describe` and a prefix (none lists everything, so filter it), and stay inside the ranges it shows. Some settings have no description because they have their own editor: `akari keys` lists every key, and `akari get --json <key>` shows its form. The lists are `dock.pinned` and `launcher.hidden`, desktop app ids such as `firefox`; change them with `akari set` and a JSON list.

## Files

| File | |
|---|---|
| `~/.config/akari/settings.json` | All settings. Written by the shell, so use `akari set` |
| `~/.config/akari/themes/`, `bars/`, `looks/` | The user's own themes, generated bars and saved looks |
| `~/.local/share/applications/akari-site-*.desktop` | The user's websites as apps, one file each and not in `settings.json`. Written by the shell: change them in Settings |
| `~/.config/hypr/custom.lua` | The user's own Hyprland lines. Loaded last, so they win over the shell's. If it isn't there, `hyprland.lua` is still one file and their lines go at its bottom |
| `~/.config/hypr/hyprland.lua`, `modules/` | The user's too: `hyprland.lua` loads the other files, `modules/` has environment, autostart, workspace, mouse and media keys |
| `~/.config/hypr/akari.lua`, `~/.config/hypr/akari/`, `~/.config/akari/hypridle.conf`, `hyprlock.conf`, `~/.config/kitty/akari.conf` | Written by the shell. Edits are lost: change the setting behind them |
| `~/.config/quickshell/akari` | A link to the shell's source. Read it to understand something, but don't edit it for a customisation |

## Rules

- Say what a setting was before you change it, so the user can go back. Before bigger changes, copy `settings.json` to a new name next to it.
- Shortcuts are the `keys` setting, a list of `{ "k": "SUPER + T", "a": "terminal" }`. Change them only when asked, keep all the others, and tell the user if the keys were taken. `akari panel keys` shows them all.
- Copy a Hyprland file before editing it. It is Lua: comments are `--` and dispatchers are `hl.dsp.*`. Look things up at https://wiki.hypr.land, because older examples use another syntax. Afterwards run `hyprctl reload` and `hyprctl configerrors`, and fix what it reports.
- Don't install packages, use sudo or change the login screen without asking. Show the command instead.
- Never print or copy `~/.config/akari/ai.key`.
- Don't lock the screen, start a recording, restart the shell or run `akari update` (it pulls a new version and restarts) unless that is what the user asked for or agreed to.

## When something is wrong

1. `akari doctor` checks programs, Hyprland's config, the install links, settings, the shell log, Qt and the login screen without changing anything.
2. `akari status` says whether the shell runs. `akari start` starts it. `qs -c akari log` prints what the shell reported; look for `ERROR` and `WARN` near the end.
3. For screens, windows and shortcuts: `hyprctl configerrors`.
4. If a panel or widget lacks its data, a helper program is often missing: `cava` for the visualiser, `ddcutil` for monitor brightness, `cliphist` for the clipboard, `gpu-screen-recorder` for recording, `easyeffects` for the equaliser, `whisper-server` and `wtype` for dictation. Optional helpers live in Akari Hello (`akari hello list`, then `akari hello install <id>`) rather than in the base install.
5. If the shell's code is at fault, explain what you found and offer to report it at https://github.com/isleap9/akari-shell. Don't patch it unasked.

### Dictation, websites, sound, clock behind the picture

- **Dictation** (`akari settings dictate.lang` opens its page) needs the `dictation` group of Akari Hello, a 574 MB speech model that the user downloads on that page, and a shortcut with the action `dictate`, which isn't there by default. "Try it" there tests it without typing; leave that to the user, because it records. "Nothing was heard": check the microphone and whether it is muted. "The model couldn't start" or "didn't answer": the graphics card's memory may be full, it takes about 1 GB. Nothing is typed when the user changes windows before the text is ready.
- **Websites as apps** (`akari settings sites`) need Chrome, Chromium, Brave, Edge, Vivaldi or Helium. With another default browser, such as Firefox, they open in one of these. If one doesn't open, its browser may be gone: that page says so, and "Opens in" picks another. Each browser and profile has its own logins. If a site has no usable icon, the user can choose a picture there.
- **Several outputs at once** (`akari panel sound`, or `akari settings sound`) shows its switch only with two or more outputs, and needs two ticked. Use that switch, not `akari set sound.together`, which skips remembering the output to go back to. It turns itself off when another program picks a single output, or when joining fails, with a notification. An unplugged output joins again when it comes back. EasyEffects is left out on purpose.
- **Equaliser** (`akari settings sound`, at the bottom) needs both `easyeffects` and `lsp-plugins-lv2`, in the `sound` group of Akari Hello. Without the plugins EasyEffects runs but nothing changes; `akari doctor` tells. EasyEffects looks for plugins only when it starts, so after installing them by hand open that page: it checks again, and restarts EasyEffects if the equaliser is on. `akari get eq.on` and `akari get eq.bands` show what is set. The shell writes this to an EasyEffects preset called `akari`, and overwrites edits to it.
- **Clock behind the picture** (`akari settings desk.behind`) needs the `depth` group of Akari Hello and a 180 MB model that the user downloads on that page. The page also says what it found on this wallpaper. The clock stays in front on purpose when nothing stands out, when more than half of it would be hidden, with a video, while arranging widgets, and when `wall.fit` isn't `crop`. Moving the clock to the edge of the person or character usually helps.
- **Rain and snow** (`wall.sky`) shows only on a workspace without windows, and never in game mode. `real` follows the weather, so it needs `weather.on`.
