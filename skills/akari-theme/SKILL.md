---
name: akari-theme
description: Create, change or fix a colour theme for the Akari desktop shell (Quickshell on Hyprland). Use when the user wants a new Akari theme or palette, wants colours from a mood, picture, brand or another theme such as Nord or Everforest, or says a theme of theirs is hard to read. For shapes, fonts and bar layout as well, use akari-look.
---

# Make an Akari theme

A theme is one JSON file in `~/.config/akari/themes/`. The shell, GTK apps such as Thunar, KDE apps, Kitty, fish, btop, cava, VS Code, Hyprland and the lock screen all take their colours from it. Never edit the shell's own code (`Schema.js`) for this.

The file name is the theme's id: lowercase letters, numbers and `-`, and not one of `akari theme list`'s own names. `~/.config/akari/themes/foggy-pine.json`:

```json
{
  "name": "Foggy Pine",
  "dark": true,
  "background": "#171c1a",
  "card": "#212826",
  "control": "#303a37",
  "outline": "#73827c",
  "text": "#dfe8e3",
  "quiet": "#a5b3ad",
  "accent": "#8fcfae",
  "warning": "#e8b06a",
  "danger": "#f08a80"
}
```

All eleven keys are needed, and colours are always `#rrggbb`.

| Key | Where it shows |
|---|---|
| `dark` | Whether this is a dark theme. Light and dark apps follow it |
| `background` | Behind everything: the bar, panels, terminal |
| `card` | Cards on a panel. One step away from the background |
| `control` | Buttons and tracks on a card. One more step |
| `outline` | Borders, and small hints, so it has to be readable |
| `text`, `quiet` | Main text, and secondary text |
| `accent` | Active things and filled buttons. The rest of the palette is made from its hue |
| `warning`, `danger` | Orange or yellow, and red, tuned to the palette |

## Steps

1. Note what is set now with `akari get theme.source`, so you can put it back.
2. If the user gave no direction, ask one short question about mood, and dark or light. Otherwise just start. If they named a picture, look at it. If they named a known palette, use its real published colours and only shift the ones that fail the check.
3. Write the file. If one with that name exists and isn't the theme you're working on, pick another name.
4. Run `akari theme check <id>` and fix what it reports until it says the theme is fine. It checks that the file is complete and the contrast is high enough.
5. Run `akari theme <id>` to put it on. After editing the file again, run the same command to see the change.
6. If you can view images and `grim` is there, say that you're taking a picture of the screen, take one with `grim <temporary file>`, look, and delete it. Otherwise ask the user how it looks.
7. Tell the user the theme's name, where the file is, and how to go back: `akari theme <what it was>`.

## What makes a good one

- Tint the greys a little towards the theme's hue. Pure grey next to a coloured accent looks unfinished, unless that is the idea.
- In a dark theme `background`, `card` and `control` get lighter in even, visible steps. In a light theme they get darker.
- One accent carries the theme. Make it clearly more colourful than everything else.
- In a dark theme the text on accent buttons is `background`, so the accent must be light. In a light theme it is white, so the accent must be dark.
- Keep `warning` and `danger` apart from each other and from the accent.

## Also useful

- `akari theme list` shows every theme, `akari theme delete <id>` removes one of the user's own. Only delete when they ask.
- To follow the wallpaper instead: `akari theme wallpaper`. To build everything from one colour: `akari set theme.accent "#8fcfae"`, then `akari theme accent`. If that is all the user wants, no file is needed.
- Colours of other apps only follow while `akari get theme.apps` is `true`.
- `~/.local/state/akari/colors.json` holds the full palette in use now.
