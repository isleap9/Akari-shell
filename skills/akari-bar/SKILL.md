---
name: akari-bar
description: Design a bar (panel, taskbar, status bar) for the Akari desktop shell (Quickshell on Hyprland) - its shape, screen edge, size, roundness and which widgets sit where - and add it to Settings > Bar > Generated bar. Use when the user asks for a new or different Akari bar, or wants to change one that was generated. For colours use akari-theme, for the whole desktop akari-look.
---

# Make an Akari bar

A generated bar is one JSON file in `~/.config/akari/bars/`. It shows up in Settings > Panels > Bar under "Generated bar", apart from the built-in Frame and Island layouts. Never edit the shell's own code (`Schema.js`, `Bar.qml`) for this.

The file name is the bar's id: lowercase letters, numbers and `-`. `~/.config/akari/bars/slim-top.json`:

```json
{
  "name": "Slim Top",
  "settings": {
    "bar.style": "island",
    "bar.edge": "top",
    "bar.size": 40,
    "bar.radius": 20,
    "bar.gap": 6,
    "bar.start": ["launcher", "workspaces"],
    "bar.center": ["island"],
    "bar.end": ["tray", "status", "session"],
    "bar.spaces": "dots"
  }
}
```

The first four settings and the three widget lists are needed. Anything else is optional, and what you leave out stays as the user has it.

## What it can set

- `bar.style`: `frame` (a frame around the whole screen) or `island` (a floating bar). There are no other shapes, so translate wishes such as "floating" or "full width" into the closer one and say so.
- `bar.edge`: `top`, `bottom`, `left` or `right`.
- `bar.start`, `bar.center`, `bar.end`: lists of widgets, each used once at most: `launcher`, `workspaces`, `apps`, `title`, `clock`, `weather`, `updates`, `command`, `island`, `shelf`, `mirror`, `ai`, `media`, `stats`, `utils`, `tray`, `status`, `settings`, `session`.
- The other `bar.`, `island.`, `tray.`, `status.`, `drawers.` and `launcher.` settings of the bar. See the names, ranges and values with `akari describe bar.` and so on. Not the user's own command widget (`bar.cmd...`) or `bar.screens`.

## Steps

1. See what there is: `akari get --json bar` and `akari bar list`. Ask one short question only if the request gives you nothing to go on.
2. Write the file. If one with that name exists and isn't the bar you're working on, pick another name.
3. Run `akari bar check <id>` and fix what it reports until it says the bar is fine. The shell must be running (`akari status`).
4. Run `akari bar <id>` to put it on. Run it again after every edit.
5. If you can view images and `grim` is there, say that you're taking a picture of the screen, take one with `grim <temporary file>`, look, and delete it. Otherwise ask the user how it looks.
6. Tell the user its name, that it is in Settings > Panels > Bar under Generated bar, and how to go back. If they had Frame, Island or a generated bar on (`akari get look.preset`, read it before step 4), that is `akari preset frame`, `akari preset island` or `akari bar <id>`. `akari preset before` returns to what was on before the last switch, so it only helps if you switched once.

## What makes a good one

- `left` and `right` bars are narrow: leave out `title`, `media` and `weather`, or keep few of them.
- `island` is the live island widget with the time, song and notifications. It belongs in the middle of an `island` bar. With it, `clock` is one clock too many.
- An island is only as long as its widgets. Five to eight widgets look calm, more turn it into a taskbar.
- Keep `bar.radius` at half of `bar.size` for a pill, and small for a strict look.
- Keep `launcher`, `status` and `session` reachable unless the user wants them gone. `tray` holds icons of running apps, so say so if you leave it out.
- `akari bar delete <id>` removes a generated bar. Only delete when the user asks.
