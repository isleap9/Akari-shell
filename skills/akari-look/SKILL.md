---
name: akari-look
description: Design a whole look for the Akari desktop shell (Quickshell on Hyprland) - bar shape, roundness, fonts, icons, motion, window gaps, desktop clock and colours together - and save it so it can be switched and shared. Use when the user asks for a rice, a complete restyle, a vibe such as cosy, minimal or retro, or wants to save, change or share a saved look. For colours only, use akari-theme, and for the bar only, akari-bar.
---

# Make an Akari look

A look is a saved set of settings in `~/.config/akari/looks/<Name>.json`. It covers the bar, island, colours, icons, motion, fonts, desktop widgets, dock, windows and notifications. It never holds the wallpaper, shortcuts, commands or anything personal.

You make one by changing settings on the running shell and then saving the result. That way every value is checked on the way.

## Steps

1. Keep a way back first: `akari looks save "Before <Name>"`. Also note `akari get wall.path` if you're going to change the wallpaper. If `akari looks list` already has that name, choose another, because saving replaces it.
2. Decide on one idea and say it in a sentence, for example "quiet paper: light, square, thin icons, almost no motion". Every setting should serve it. Ask one short question only if the request gives you nothing to go on.
3. Read what can be set, and which values are allowed. Don't guess keys or ranges:
   ```bash
   akari describe look.
   akari describe motion.
   ```
   Do the same for `bar.`, `island.`, `icons.`, `fonts.`, `desk.`, `dock.`, `win.` and `notif.` as far as you need them. Stay inside the ranges shown: the shell doesn't refuse a number outside them.
4. Start from a layout: `akari preset frame` (a frame around the screen), `tabs`, `ends` or `notch` (the same frame, thin, with bulges around the widgets) or `island` (a floating island). `akari preset` lists the others, such as `pills` and `blades`. `bar.rest` gives the bar another look on an empty workspace. For a bar that is none of these, use the akari-bar skill. `akari set bar.edge top` moves it (`top`, `bottom`, `left`, `right`).
5. Colours: use a theme from `akari theme list`, or make one with the akari-theme skill.
6. Change settings with `akari set <key> <value>`. It says so when a key or type is wrong.
7. If you can view images and `grim` is there, say that you're taking a picture of the screen, take one with `grim <temporary file>`, look, and delete it. Otherwise ask the user how it looks. Fix what doesn't fit.
8. Save it: `akari looks save "<Name>"` (letters, numbers, spaces, `_`, `-`).
9. Tell the user what the idea was, what you changed, and how to go back: `akari looks use "Before <Name>"`.

## What carries a look

| Settings | What they do |
|---|---|
| `look.radius`, `bar.radius`, `win.` rounding | Square and strict, or soft and round. Keep them related |
| `look.gap`, window gaps | Dense or airy |
| `look.opacity`, `look.blur` | Solid or glass. Glass needs a calm wallpaper to stay readable |
| `look.shape`, `look.colorful`, `icons.style`, `icons.weight` | Playful or plain |
| `desk.clock`, `desk.lyricsStyle`, `look.lampDay` | The clock's style, lyrics small or as the centrepiece, and a glow that follows the day |
| `motion.speed`, `motion.bounce` | Lively or still. 0 speed turns animation off |
| `fonts.ui`, `fonts.mono` | The voice. Only use fonts that `fc-list : family` shows |

## Rules

- Don't change shortcuts (`keys`), screens, input, power or lock settings for a look.
- Don't install fonts, icons or packages yourself. Say what is missing and give the command.
- Change the wallpaper (`akari set wall.path /full/path.jpg`) only when asked, and with a picture the user has. Screens with a picture of their own (`wall.each`) keep it.
- `bar.start`, `bar.center` and `bar.end` are JSON lists of widget names, so read them with `akari get --json bar.end` first and keep the widgets the user has unless the idea needs otherwise.

## Sharing

The file in `~/.config/akari/looks/` is all someone needs, except for a theme of the user's own: then `~/.config/akari/themes/<id>.json` has to go along. Without it the look falls back to the wallpaper's colours.
