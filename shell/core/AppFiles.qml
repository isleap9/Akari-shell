pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Fonts, the pointer and the shell's colours for other apps: GTK, Thunar, KDE, Kitty, cava, btop and fish. Sys says when.
// VS Code and Spotify are in AppColours.qml.
Singleton {
  id: root
  readonly property var o: Cfg.o
  FileView { id: fontFile; printErrors: false; onSaved: Sys.sh("fc-cache") }
  function writeFonts() {
    const f = o.fonts, bool = (b) => b ? "true" : "false"
    Sys.gset("font-name", f.ui + " " + f.apps); Sys.gset("document-font-name", f.doc + " " + f.apps); Sys.gset("monospace-font-name", f.mono + " " + f.apps)
    Sys.gset("text-scaling-factor", f.scale); Sys.gset("font-antialiasing", f.aa); Sys.gset("font-hinting", f.hint); Sys.gset("font-rgba-order", f.rgb)
    const esc = (s) => String(s).replace(/&/g, "&amp;").replace(/</g, "&lt;")
    const alias = (a, b) => `  <match><test name="family"><string>${a}</string></test><edit name="family" mode="prepend" binding="strong"><string>${esc(b)}</string></edit></match>\n`
    const edit = (n, t, v) => `<edit name="${n}" mode="assign"><${t}>${v}</${t}></edit>`
    fontFile.path = Cfg.conf + "/fontconfig/conf.d/99-akari.conf"
    fontFile.setText(`<?xml version="1.0"?>\n<!DOCTYPE fontconfig SYSTEM "fonts.dtd">\n<fontconfig>\n` + alias("sans-serif", f.ui) + alias("system-ui", f.ui) + alias("serif", f.doc) + alias("monospace", f.mono)
      + `  <match target="font">${edit("antialias", "bool", bool(f.aa !== "none"))}${edit("hinting", "bool", bool(f.hint !== "none"))}${edit("hintstyle", "const", "hint" + f.hint)}${edit("rgba", "const", f.aa === "rgba" ? f.rgb : "none")}</match>\n</fontconfig>\n`)
  }
  function writePointer() {
    if (o.pointer.theme) { Sys.gset("cursor-theme", o.pointer.theme); Sys.sh("hyprctl setcursor " + Sys.q(o.pointer.theme) + " " + o.pointer.size) }
    Sys.gset("cursor-size", o.pointer.size)
    writeXPointer()
  }
  // Chromium's X11 side, so Spotify and Steam, never reads XCURSOR_THEME. It takes the theme called "default", which is Adwaita
  // until the user has one. One that is a link or has pointers of its own is left alone, and a file of the user's is kept as a copy.
  function writeXPointer() {
    const t = o.pointer.theme === "default" ? "" : o.pointer.theme
    Sys.sh(`d=${Sys.q((Quickshell.env("XDG_DATA_HOME") || Cfg.home + "/.local/share") + "/icons/default")}; f="$d/index.theme"; old="$f.before-akari"; t=${Sys.q(t)}
      if [ -L "$d" ] || [ -e "$d/cursors" ]; then exit; fi
      mine() { grep -qs '^# Written by Akari' "$f"; }
      if [ -z "$t" ]; then mine || exit; rm "$f"; if [ -e "$old" ]; then mv "$old" "$f"; else rmdir "$d"; fi; exit; fi
      mkdir -p "$d" || exit
      if [ -e "$f" ] && ! mine; then mv "$f" "$old" || exit; fi
      printf '# Written by Akari, from Settings > Mouse & keyboard.\\n[Icon Theme]\\nName=Default\\nInherits=%s\\n' "$t" > "$f"`)
  }
  FileView { id: kitty; printErrors: false; onSaved: Sys.sh("pkill -USR1 -x kitty") }
  FileView { id: gtk; printErrors: false; onSaved: {
    // Adds one import line to gtk.css, once. Remove it and turn off "Colour apps too" to undo.
    Sys.sh(`for v in 3 4; do d=${Sys.q(Cfg.conf)}/gtk-$v.0; mkdir -p "$d"; cp ${Sys.q(Cfg.dir + "/gtk.css")} "$d/akari.css"; touch "$d/gtk.css"; grep -q akari.css "$d/gtk.css" || sed -i '1{h;s/.*/@import url("akari.css");/;G}' "$d/gtk.css"; [ -s "$d/gtk.css" ] || echo '@import url("akari.css");' > "$d/gtk.css"; done`)
  } }
  FileView { id: kde; printErrors: false; onSaved: {
    // Picks the scheme for KDE apps, unless you already chose one. They read it when they start.
    Sys.sh("command -v kwriteconfig6 >/dev/null || exit 0; k='--file kdeglobals --group UiSettings --key ColorScheme'; [ -n \"$(kreadconfig6 $k)\" ] || kwriteconfig6 $k Akari")
  } }
  FileView { id: cava; printErrors: false; onSaved: {
    // Selects the theme once, unless you set your own. USR2 makes an open cava read its colours again.
    Sys.sh(`command -v cava >/dev/null || exit 0; f=${Sys.q(Cfg.conf + "/cava/config")}; if [ ! -s "$f" ]; then printf "[color]\\ntheme = 'akari'\\n" > "$f"; elif ! grep -Eq "^[[:space:]]*(theme|foreground|gradient)[[:space:]]*=" "$f"; then if grep -q '^\\[color\\]' "$f"; then sed -i "/^\\[color\\]/a theme = 'akari'" "$f"; else printf "\\n[color]\\ntheme = 'akari'\\n" >> "$f"; fi; fi; pkill -USR2 -x cava`)
  } }
  FileView { id: btop; printErrors: false; onSaved: {
    Sys.sh(`command -v btop >/dev/null || exit 0; f=${Sys.q(Cfg.conf + "/btop/btop.conf")}; if [ ! -s "$f" ]; then echo 'color_theme = "akari"' > "$f"; else sed -i 's/^color_theme = "Default"/color_theme = "akari"/' "$f"; fi; pkill -USR2 -x btop`)
  } }
  function writeMonitors(c) {
    const gradient = ["green", "teal", "sky", "sapphire", "blue", "lavender", "mauve", "maroon"]
    cava.path = Cfg.conf + "/cava/themes/akari"
    cava.setText("[color]\nbackground = default\nforeground = '" + c.onSurface + "'\ngradient = 1\ngradient_count = 8\n"
      + gradient.map((n, i) => "gradient_color_" + (i + 1) + " = '" + c[n] + "'").join("\n") + "\n")
    const t = {
      main_bg: c.surface, main_fg: c.onSurface, title: c.onSurface, hi_fg: c.primary,
      selected_bg: c.surfaceContainer, selected_fg: c.primary, inactive_fg: c.outline,
      graph_text: c.tertiary, meter_bg: c.outline, proc_misc: c.tertiary,
      cpu_box: c.mauve, mem_box: c.green, net_box: c.maroon, proc_box: c.blue,
      div_line: c.outlineVariant, box_border: c.outline, box_title: c.primary, box_hi: c.tertiary
    }
    const ramp = (names, cols) => names.forEach((n) => ["start", "mid", "end"].forEach((s, i) => t[n + "_" + s] = cols[i]))
    ramp(["temp"], [c.green, c.yellow, c.red])
    ramp(["cpu"], [c.teal, c.sapphire, c.lavender])
    ramp(["free"], [c.mauve, c.lavender, c.blue])
    ramp(["cached"], [c.sapphire, c.blue, c.lavender])
    ramp(["available"], [c.peach, c.maroon, c.red])
    ramp(["used"], [c.green, c.teal, c.sky])
    ramp(["download"], [c.peach, c.maroon, c.red])
    ramp(["upload"], [c.green, c.teal, c.sky])
    ramp(["process"], [c.sapphire, c.lavender, c.mauve])
    btop.path = Cfg.conf + "/btop/themes/akari.theme"
    btop.setText(Object.keys(t).map((k) => "theme[" + k + "]=\"" + t[k] + "\"").join("\n") + "\n")
  }
  function writeKde(c) {
    const rows = (list) => list.map((x) => x[0] + "=" + x[1]).join("\n") + "\n"
    const section = (name, bg, alt, fg, dim, active, hover) => "\n[Colors:" + name + "]\n" + rows([
      ["BackgroundNormal", bg], ["BackgroundAlternate", alt], ["ForegroundNormal", fg], ["ForegroundInactive", dim],
      ["ForegroundActive", active], ["ForegroundLink", c.klink], ["ForegroundVisited", c.kvisited],
      ["ForegroundNegative", c.knegative], ["ForegroundNeutral", c.kneutral], ["ForegroundPositive", c.kpositive],
      ["DecorationFocus", c.primary], ["DecorationHover", hover]
    ])
    const selected = (name) => "\n[Colors:" + name + "]\n" + rows([
      ["BackgroundNormal", c.primary], ["BackgroundAlternate", c.primary],
      ["ForegroundNormal", c.onPrimary], ["ForegroundInactive", c.onPrimary], ["ForegroundActive", c.onPrimary],
      ["ForegroundLink", c.klinkSelection], ["ForegroundVisited", c.kvisitedSelection],
      ["ForegroundNegative", c.knegativeSelection], ["ForegroundNeutral", c.kneutralSelection], ["ForegroundPositive", c.kpositiveSelection],
      ["DecorationFocus", c.primary], ["DecorationHover", c.secondary]
    ])
    const viewHover = Theme.dark ? c.inversePrimary : c.secondaryFixed
    let text = "[General]\nName=Akari\nColorScheme=Akari\nshadeSortColumn=true\n\n[KDE]\ncontrast=4\n"
    text += "\n[ColorEffects:Disabled]\nColor=" + c.surfaceContainer + "\nColorAmount=0.5\nColorEffect=3\nContrastAmount=0\nContrastEffect=0\nIntensityAmount=0\nIntensityEffect=0\n"
    text += "\n[ColorEffects:Inactive]\nChangeSelectionColor=true\nColor=" + c.surfaceContainerLowest + "\nColorAmount=0.025\nColorEffect=0\nContrastAmount=0.1\nContrastEffect=0\nEnable=" + (Theme.dark ? "true" : "false") + "\nIntensityAmount=0\nIntensityEffect=0\n"
    text += section("Button", c.surfaceContainerHigh, c.surfaceContainerHighest, c.onSurface, c.outline, c.onSurface, c.primary)
    text += section("Complementary", c.surfaceContainer, c.surface, c.onSurfaceVariant, c.outline, c.inverseSurface, c.primary)
    text += section("Header", c.surfaceContainer, c.surfaceContainer, c.onSurfaceVariant, c.outline, c.inverseSurface, c.primary)
    text += section("Header][Inactive", c.surfaceContainer, c.surfaceContainer, c.onSurfaceVariant, c.outline, c.inverseSurface, c.primary)
    text += section("Tooltip", c.surfaceContainer, c.surfaceContainerHighest, c.onSurface, c.outline, c.onSurface, c.primary)
    text += section("View", Theme.dark ? c.surfaceDim : c.surfaceBright, c.surfaceContainer, c.onSurface, c.outline, c.inverseSurface, viewHover)
    text += section("Window", c.surfaceContainer, c.surfaceContainerHighest, c.onSurfaceVariant, c.outline, c.klink, c.primary)
    text += selected("Selection")
    text += "\n[WM]\nactiveBackground=" + c.surfaceContainerHighest + "\nactiveBlend=" + (Theme.dark ? "252,252,252" : "227,229,231")
      + "\nactiveForeground=" + c.onSurface + "\ninactiveBackground=" + c.secondaryContainer
      + "\ninactiveBlend=" + (Theme.dark ? "161,169,177" : "239,240,241")
      + "\ninactiveForeground=" + (Theme.dark ? c.onSecondaryContainer : c.onSurfaceVariant) + "\n"
    kde.path = (Quickshell.env("XDG_DATA_HOME") || Cfg.home + "/.local/share") + "/color-schemes/Akari.colors"
    kde.setText(text)
  }
  // GTK 3 ignores color-scheme. It needs its own switch, and adw-gtk3 (if installed) to use the shell's colours.
  // A GTK theme you picked yourself is left alone.
  function writeGtk3() {
    const dark = Theme.dark
    Sys.sh(`d=${Sys.q(Cfg.conf + "/gtk-3.0")}; f="$d/settings.ini"; k=gtk-application-prefer-dark-theme; mkdir -p "$d"; touch "$f"
      if grep -q "^$k *=" "$f"; then sed -i "s/^$k *=.*/$k=${dark ? 1 : 0}/" "$f"
      elif grep -q '^\\[Settings\\]' "$f"; then sed -i "/^\\[Settings\\]/a $k=${dark ? 1 : 0}" "$f"
      else printf '[Settings]\\n%s\\n' "$k=${dark ? 1 : 0}" >> "$f"; fi
      case "$(gsettings get org.gnome.desktop.interface gtk-theme)" in "''"|"'Adwaita'"|"'adw-gtk3'"|"'adw-gtk3-dark'") ;; *) exit ;; esac
      t=Adwaita; for x in "$HOME/.themes" "$HOME/.local/share/themes" /usr/share/themes; do [ -d "$x/adw-gtk3" ] && t=adw-gtk3${dark ? "-dark" : ""}; done
      gsettings set org.gnome.desktop.interface gtk-theme "$t"`)
  }
  // A colour for GTK CSS, with alpha when it is see-through.
  function cssColor(color, alpha) {
    const q = Qt.color(color), a = alpha === undefined ? q.a : Math.max(0, Math.min(1, alpha))
    if (a >= 0.999) return "#" + Sys.hex(color)
    return "rgba(" + Math.round(q.r * 255) + ", " + Math.round(q.g * 255) + ", " + Math.round(q.b * 255) + ", " + (Math.round(a * 100) / 100) + ")"
  }
  // Thunar is a GTK app, so the named colours above reach it. These rules give it the shell's cards,
  // rounded controls and transparency (the Opacity setting). Thunar reads it when it starts.
  function thunarCss(c) {
    const op = Theme.opacity, cardA = op < 1 ? 0.55 : 1, fieldA = op < 1 ? 0.65 : 1
    const col = (x, a) => cssColor(x, a)
    const win = col(c.surface, op), card = col(c.surfaceContainerLow, cardA), field = col(c.surfaceContainerHigh, fieldA)
    const fieldFocus = col(c.surfaceContainer, fieldA), fg = col(c.onSurface), dim = col(c.onSurfaceVariant)
    const primary = col(c.primary), hover = col(c.onSurface, 0.08), tint = col(c.primary, 0.18)
    const secondBg = col(c.secondaryContainer), secondInk = col(c.onSecondaryContainer), line = col(c.outlineVariant)
    const motion = Cfg.o.motion.speed > 0 && Theme.ms(160) > 0, trans = Theme.ms(160), fade = Theme.ms(300)
    const tr = (p) => motion ? "  transition: " + p.split(", ").map((x) => x + " " + trans + "ms ease").join(", ") + ";\n" : ""
    const anim = motion ? "\n.thunar .sidebar, .thunar .standard-view { animation: akari-thunar-in " + fade + "ms ease both; }\n"
      + ".thunar .sidebar { animation-delay: " + Theme.ms(50) + "ms; }\n"
      + ".thunar .standard-view { animation-delay: " + Theme.ms(90) + "ms; }\n"
      + "@keyframes akari-thunar-in { from { opacity: 0; } to { opacity: 1; } }" : ""
    return `/* Thunar in the shell's palette and opacity. Reopen Thunar after a change. */
.thunar.background {
  background-color: ${win};
  background-image: none;
  color: ${fg};
}
.thunar .titlebar,
.thunar headerbar {
  background-color: transparent;
  background-image: none;
  border: none;
  box-shadow: none;
}
.thunar .titlebar {
  padding: 8px 10px 2px 10px;
}
.thunar .titlebutton.close {
  margin: 0 12px 0 0;
}
.thunar menubar {
  background-color: transparent;
  background-image: none;
  border: none;
  box-shadow: none;
}
.thunar toolbar {
  background-color: transparent;
  background-image: none;
  border: none;
  box-shadow: none;
  padding: 4px 8px;
}
.thunar toolbar button {
  margin: 0 2px;
  padding: 6px;
  border: none;
  border-radius: 10px;
  background-color: transparent;
  background-image: none;
  box-shadow: none;
${tr("background-color, color")}}
.thunar toolbar button:hover {
  background-color: ${hover};
}
.thunar toolbar button:checked {
  background-color: ${tint};
  color: ${primary};
}
.thunar button.toggle:checked {
  color: ${primary};
}
.thunar .image-button {
  margin: 0 0 0 4px;
  padding: 6px;
  border-radius: 12px;
${tr("background-color")}}
.thunar .image-button:hover {
  background-color: ${hover};
}
.thunar paned > separator {
  min-width: 4px;
  min-height: 4px;
  background-color: transparent;
  background-image: none;
  border: none;
  box-shadow: none;
}
.thunar .sidebar {
  padding: 6px 4px 6px 8px;
  background-color: transparent;
  background-image: none;
  border: none;
  box-shadow: none;
}
.thunar .sidebar .view {
  padding: 6px 4px;
  border-radius: 12px;
  background-color: transparent;
  background-image: none;
  color: ${fg};
${tr("background-color, color")}}
.thunar .sidebar .view:hover {
  background-color: ${hover};
}
.thunar .sidebar .view:selected {
  background-color: ${secondBg};
  color: ${secondInk};
}
.thunar .standard-view {
  margin: 8px 12px 0 2px;
  padding: 10px;
  border: none;
  border-radius: 16px;
  background-color: ${card};
  background-image: none;
  box-shadow: none;
${tr("background-color")}}
.thunar .standard-view viewport,
.thunar .standard-view .view,
.thunar .standard-view .view *:not(.rubberband) {
  background-color: transparent;
  background-image: none;
}
.thunar .standard-view .view:selected {
  background-color: ${tint};
  color: ${primary};
}
.thunar .standard-view .view *:selected {
  color: ${primary};
}
.thunar .standard-view .rubberband {
  background-color: ${col(c.primary, 0.15)};
  border: 1px solid ${col(c.primary, 0.45)};
}
.thunar .standard-view treeview.view header button {
  background-color: transparent;
  background-image: none;
  border: none;
  box-shadow: none;
  color: ${dim};
}
.thunar notebook {
  background-color: transparent;
}
.thunar notebook > header {
  background-color: transparent;
  background-image: none;
  border: none;
  box-shadow: none;
}
.thunar notebook > header.top {
  padding: 2px 10px 4px 2px;
}
.thunar notebook > header.top > tabs > tab,
.thunar notebook > header.top tabs .reorderable-page {
  margin: 0 4px 0 0;
  padding: 6px 12px;
  border: none;
  border-radius: 12px;
  background-color: transparent;
  background-image: none;
  box-shadow: none;
${tr("background-color, color")}}
.thunar notebook > header.top > tabs > tab:hover,
.thunar notebook > header.top tabs .reorderable-page:hover {
  background-color: ${hover};
}
.thunar notebook > header.top > tabs > tab:checked,
.thunar notebook > header.top tabs .reorderable-page:checked {
  background-color: ${tint};
  color: ${primary};
}
.thunar entry {
  padding: 6px 12px;
  border: 1px solid ${line};
  border-radius: 16px;
  background-color: ${field};
  background-image: none;
  color: ${fg};
  box-shadow: none;
${tr("background-color, border-color")}}
.thunar entry:focus {
  border-color: ${primary};
  background-color: ${fieldFocus};
  box-shadow: none;
}
.thunar entry selection {
  background-color: ${col(c.primary, 0.35)};
  color: ${fg};
}
.thunar .path-bar-button {
  margin: 0 2px;
  padding: 6px 12px;
  border: none;
  border-radius: 16px;
  background-color: ${card};
  background-image: none;
  box-shadow: none;
${tr("background-color, color")}}
.thunar .path-bar-button:hover {
  background-color: ${hover};
}
.thunar .path-bar-button:checked {
  background-color: ${tint};
  color: ${primary};
}
.thunar statusbar {
  margin: 8px 12px 12px 2px;
  padding: 8px 12px;
  border-radius: 14px;
  background-color: ${card};
  background-image: none;
  color: ${dim};
}
.thunar .preview-pane {
  background-color: transparent;
  background-image: none;
  border: none;
  box-shadow: none;
}
.thunar .preview-pane .image,
.thunar box.vertical .image {
  margin: 12px;
}${anim}
`
  }
  // Thunar only lists Home and Desktop until you bookmark the rest, unlike Dolphin's Places.
  function writeThunarBookmarks() {
    Sys.sh(`f=${Sys.q(Cfg.conf + "/gtk-3.0/bookmarks")}; [ -s "$f" ] && exit 0; mkdir -p "$(dirname "$f")"
      for k in DOCUMENTS DOWNLOAD MUSIC PICTURES VIDEOS PUBLICSHARE TEMPLATES PROJECTS; do
        d=$(xdg-user-dir "$k" 2>/dev/null) || continue; [ -d "$d" ] || continue
        if [ "$d" = "$HOME" ] || [ "$d" = "$HOME/Desktop" ]; then continue; fi
        u=$(printf 'file://%s' "$d" | sed 's/ /%20/g')
        grep -qxF "$u" "$f" 2>/dev/null && continue
        printf '%s\\n' "$u" >> "$f"
      done`)
  }
  function writeApps() {
    Sys.writePalette()
    Sys.gset("color-scheme", Theme.dark ? "prefer-dark" : "prefer-light")
    if (!o.theme.apps) return
    writeGtk3()
    const c = Theme.all
    const gtkRows = [
      ["accent_color", c.primary], ["accent_bg_color", c.primary], ["accent_fg_color", c.onPrimary],
      ["window_bg_color", c.background], ["window_fg_color", c.onBackground],
      ["view_bg_color", c.surfaceContainerLowest], ["view_fg_color", c.onSurface],
      ["headerbar_bg_color", c.surfaceContainer], ["headerbar_fg_color", c.onSurface],
      ["headerbar_backdrop_color", c.surface], ["headerbar_shade_color", c.surfaceContainerHighest],
      ["popover_bg_color", c.surfaceContainer], ["popover_fg_color", c.onSurface],
      ["card_bg_color", c.surfaceContainerLow], ["card_fg_color", c.onSurface],
      ["dialog_bg_color", c.surfaceContainerHigh], ["dialog_fg_color", c.onSurface],
      ["sidebar_bg_color", c.surfaceContainerLow], ["sidebar_fg_color", c.onSurface],
      ["sidebar_backdrop_color", c.surfaceDim], ["sidebar_shade_color", c.surfaceContainerHighest],
      ["destructive_color", c.error], ["destructive_bg_color", c.error], ["destructive_fg_color", c.onError],
      ["success_color", c.success], ["success_bg_color", c.success], ["success_fg_color", c.onSuccess],
      ["warning_color", c.warning], ["warning_bg_color", c.warning], ["warning_fg_color", c.onWarning],
      ["error_color", c.error], ["error_bg_color", c.error], ["error_fg_color", c.onError],
      ["theme_bg_color", c.background], ["theme_fg_color", c.onBackground],
      ["theme_base_color", c.surfaceContainerLowest], ["theme_text_color", c.onSurface],
      ["theme_selected_bg_color", c.primary], ["theme_selected_fg_color", c.onPrimary],
      ["theme_unfocused_bg_color", c.surface], ["theme_unfocused_fg_color", c.onSurfaceVariant],
      ["theme_unfocused_base_color", c.surfaceContainerLow], ["theme_unfocused_text_color", c.onSurface],
      ["theme_unfocused_selected_bg_color", c.secondaryContainer], ["theme_unfocused_selected_fg_color", c.onSecondaryContainer],
      ["insensitive_fg_color", c.outline], ["insensitive_bg_color", c.surfaceContainer],
      ["borders", c.outlineVariant], ["unfocused_borders", c.outlineVariant]
    ]
    gtk.path = Cfg.dir + "/gtk.css"
    gtk.setText(gtkRows.map((x) => "@define-color " + x[0] + " " + x[1] + ";").join("\n") + "\n\n" + thunarCss(c))
    const ansi = Array.from({ length: 16 }, (_, i) => c["term" + i])
    kitty.path = Cfg.conf + "/kitty/akari.conf"
    kitty.setText("background_opacity " + Theme.opacity.toFixed(2) + "\nbackground " + c.surface + "\nforeground " + c.onSurface
      + "\ncursor " + c.primary + "\ncursor_text_color " + c.onPrimary
      + "\nselection_background " + c.primaryContainer + "\nselection_foreground " + c.onPrimaryContainer
      + "\nurl_color " + c.tertiary
      + "\nactive_tab_background " + c.surfaceContainerHigh + "\nactive_tab_foreground " + c.primary
      + "\ninactive_tab_background " + c.surfaceContainerLow + "\ninactive_tab_foreground " + c.onSurfaceVariant
      + "\n" + ansi.map((col, i) => "color" + i + " " + col).join("\n")
      + "\nfont_family " + o.fonts.mono + "\n")
    writeKde(c)
    writeMonitors(c)
    AppColours.write(c, Theme.dark)
    // Universal variables reach every open fish at once. The accent goes last, because it triggers the repaint.
    Sys.sh("command -v fish >/dev/null && fish -c " + Sys.q([["ink", c.onPrimary], ["ctl", c.surfaceContainerHighest], ["fg", c.onSurface], ["bad", c.error], ["accent", c.primary]].map((x) => "set -U akari_" + x[0] + " " + Sys.hex(x[1])).join("; ")))
  }
}
