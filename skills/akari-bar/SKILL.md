---
name: akari-bar
description: Invent a new bar (panel, taskbar, status bar) for the Akari desktop shell (Quickshell on Hyprland) from a description - its own silhouette, pieces, corners, colours, outline, size, edge and widgets - and add it to Settings > Panels > Bar > Generated bars. Use when the user describes a bar they want, asks for a new or different Akari bar, or wants to change one that was generated. For colours of the whole shell use akari-theme, for the whole desktop akari-look.
---

# Make an Akari bar

The user describes a bar, and you draw it. There is always a thin frame around the screen. Every generated bar runs on one of two engines, `frame` (the bar is part of it) or `island` (the bar floats inside it), which handle panels, pointing, dragging and notifications. On top of that it gets a **form** of its own: up to six pieces that make its silhouette. When a panel opens, the pieces flow together into one plain bar and part again afterwards. That works by itself for every form.

So a new bar needs a form. A file with only other sizes and widgets is the built-in bar again, and not what was asked for, unless the user really only wants that.

A bar is one JSON file, `~/.config/akari/bars/<id>.json`. The id has lowercase letters, numbers and `-`. It shows up in Settings > Panels > Bar > Generated bars. Never edit the shell's own code (`Schema.js`, `Bar.qml`) for this.

```json
{
  "name": "Neon Blades",
  "settings": {
    "bar.style": "island", "bar.edge": "top", "bar.size": 46, "bar.radius": 6, "bar.gap": 8,
    "bar.length": 70, "bar.compact": false,
    "bar.start": ["launcher", "workspaces"], "bar.center": ["island"], "bar.end": ["tray", "status", "session"]
  },
  "form": {
    "pieces": [
      { "on": "start", "slant": 14, "grow": [14, 14], "radius": 4, "fill": "primaryC" },
      { "on": "center", "slant": 14, "grow": [14, 14], "radius": 4 },
      { "on": "end", "slant": 14, "grow": [14, 14], "radius": 4, "fill": "secondC" }
    ],
    "line": { "color": "accent", "width": 2 },
    "glow": "accent"
  }
}
```

## The form

| Key | |
|---|---|
| `pieces` | 1 to 6 pieces, needed |
| `melt` | 0 to 40. How softly pieces that touch or nearly touch run into each other, like drops. 0 keeps them crisp |
| `line` | Outline: `color` and `width` (0 to 6). It also follows the open panels |
| `glow` | A colour for the shadow, for a neon look. It needs `bar.shadow` on |
| `opacity` | 0 to 100. Leave it out to follow the user's own setting |

A piece, where everything is optional:

| Key | Default | |
|---|---|---|
| `on` | `bar` | What it is placed on: `bar` (all of it), `start`, `center` or `end` (one group of widgets, and as long as they are), `screen` (the whole edge) |
| `span` | `[0, 1]` | Which stretch of that, as fractions. `[0.4, 0.6]` is the middle fifth |
| `grow` | `[0, 0]` | Pixels added before and after. Negative makes it shorter |
| `cross` | `[0, 1]` | From where to where across the bar's thickness, 0 at the side of the screen's edge, 1 at the inner side. -0.5 to 1.5, so `[0.44, 0.56]` is a thin wire and `[0.9, 1]` an underline |
| `edge` | `false` | Grows out of the frame and flares out there, like a notch. Use `"bar.gap": 0` with it on an island |
| `radius` | `bar.radius` | 0 to 60. Half of `bar.size` makes a pill |
| `corner` | `round` | `round`, `cut` (straight, bevelled) or `scoop` (hollow, like a ticket) |
| `slant` | 0 | -60 to 60 pixels, leans the piece over |
| `cut` | `false` | Takes this piece away from the others: gaps, bites, holes |
| `fill`, `fade` | `bg` | Colour, and the colour it runs into along the bar for a gradient |

Fills: `bg`, `low`, `card`, `high`, `ctl` (greys, from the background up), `primaryC`, `secondC`, `thirdC` (tinted). Outline and glow can also be `faint`, `line`, `fg`, `accent`, `second`, `third`, `bad`, `warn`. They come from the user's theme, so there are no hex colours. A fill too close to the text is darkened or lightened by the shell.

Settings that go well with a form, for the island: `bar.length` (shortest length in % of the screen, which spreads the groups apart), `bar.space` (pixels between the groups), `bar.place` (`start`, `center`, `end` along the edge), `bar.gap`. For both: `bar.air` (between widgets), `bar.pills` (what lies behind the widgets: `tonal` a pill behind each, `quiet` none, `mixed` only behind the main ones; `quiet` suits busy forms), and `bar.wave` with the other `bar.wave*` settings, a music visualiser that follows the form (only when they ask for one). On the `frame` engine the bar's own strip is as thin as the rest of the frame (`bar.rim`), and the pieces swell out of it.

## Ideas to start from

Mix these and go further. Most of them come with the shell already (`akari preset`). Don't hand them back as they are when the description says something else.

- **Separate pills:** `bar.length` 96, and `{ "on": "start", "grow": [4, 4] }`, the same for `center` and `end`.
- **Notch:** `bar.gap` 0, `bar.space` 20, one piece `{ "edge": true, "grow": [10, 10] }`.
- **Beads on a wire:** `melt` 14, `{ "cross": [0.44, 0.56], "radius": 3, "fill": "ctl" }` and a piece on each group with `"fill": "card"`.
- **Ticket:** `{ "corner": "scoop", "radius": 14, "grow": [16, 16], "fill": "primaryC", "fade": "thirdC" }` with a thin accent line.
- **Tabs on the frame:** engine `frame`, `melt` 20, `{ "on": "start", "edge": true, "grow": [8, 8] }` and so on.
- **Cockpit:** `bar.gap` 0, `{ "edge": true, "corner": "cut", "radius": 16, "grow": [14, 14] }`, and a bite `{ "on": "center", "cross": [0.88, 1.2], "grow": [-60, -60], "radius": 6, "cut": true }`.
- **Underlined groups:** a piece on each group, and `{ "on": "center", "cross": [0.92, 1], "radius": 2, "fill": "primaryC" }` after it. Later pieces lie on top.

## Steps

1. Read what is on now, so you can tell the user how to go back: `akari get look.preset` and `akari get --json bar`.
2. Turn the description into a silhouette before you write anything: what outline would someone recognise? "Drifting capsule" could be a pill with two small drops melting off its ends, "circuit board" a wire with bevelled chips. Say it in a sentence. Ask one short question only if there is nothing to go on.
3. Choose the engine: `frame` when it should grow out of the frame along the whole edge, otherwise `island`. Plain tabs, ends, a notch, an island and pills are built in (`akari preset`), so offer those when that is all they want.
4. Write the file. If the name is taken by another bar, pick another. A bar that is being changed keeps its name.
5. `akari bar check <id>`, and fix what it reports. If it says "Not ready", the shell is reloading: wait a few seconds.
6. `akari bar <id>` puts it on. Run it again after every edit.
7. If you can view images and `grim` is there, say that you're taking a picture of the screen, take one with `grim <temporary file>`, look closely at the bar, and delete it. Check that every widget sits on a piece, that ends aren't cramped, and that it looks like the description. Improve it at least once. Without images, ask the user how it looks.
8. Tell the user the name, that it is in Settings > Panels > Bar > Generated bars, and how to go back: `akari preset <name>` or `akari bar <id>`, whichever they had.

## Watch out for

- Needed in `settings`: `bar.style`, `bar.edge`, `bar.size`, `bar.radius`, `bar.start`, `bar.center`, `bar.end`. Settings you leave out stay as the user has them, so set those the design depends on. With `bar.compact` on, an island hides its outer groups until it is pointed at, so set it to `false` unless that is the idea.
- Widgets, each once at most: `launcher`, `workspaces`, `apps`, `title`, `clock`, `weather`, `updates`, `command`, `island`, `shelf`, `mirror`, `ai`, `usage`, `media`, `stats`, `utils`, `tray`, `status`, `settings`, `session`. `island` shows time, song and notifications, so it replaces `clock`. `status` also shows the microphone, the camera and downloads while they are in use. `usage` shows how much of the Claude Code and OpenCode plans is used. Keep `launcher`, `status` and `session` unless the user wants them gone.
- A group without widgets has no piece. A widget with no piece behind it floats on the wallpaper and can be unreadable.
- Slanted, cut and scooped pieces need `grow` of about the slant or the radius, or widgets stick out of the corners.
- `left` and `right` bars are narrow. Leave out `title`, `media` and `weather` there. Pieces turn along by themselves.
- Other settings of the bar: `akari describe bar.`, also `island.`, `tray.`, `status.`, `launcher.`. Not `bar.cmd...` or `bar.screens`, which are the user's own.
- Not possible: pictures, text of your own, new widgets, bars on two edges, endless animation. Say so and offer the closest thing.
- `akari bar delete <id>` removes a generated bar. Only when the user asks.
