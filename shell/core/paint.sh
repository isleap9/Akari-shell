#!/usr/bin/env bash
# Hands the shell's colours to VS Code and Spotify. AppColours.qml writes them to ~/.config/akari/apps and calls this.
# Usage: paint.sh code | spotify | spotify-off
conf=${XDG_CONFIG_HOME:-$HOME/.config}; from=$conf/akari/apps; state=${XDG_STATE_HOME:-$HOME/.local/state}/akari/apps
mkdir -p "$state"
exec 9> "$state/lock.$1"; flock -w 60 9 || exit 1      # one at a time: colours can change again before this is done
say() { command -v notify-send > /dev/null && notify-send -a Akari "$1" "$2"; }

# ---- VS Code, Code - OSS and VSCodium: a small extension with one theme, which they read again when it changes
paint_code() {
  local cmd dir user work
  for cmd in code codium; do
    command -v "$cmd" > /dev/null || continue
    # Installed once. Take it out in the app and it stays out.
    if [ ! -e "$state/$cmd" ]; then
      work=$(mktemp -d) || return 1
      mkdir -p "$work/extension/themes"; cp "$from/code.json" "$work/extension/themes/akari.json"
      cat > "$work/extension/package.json" << 'J'
{
  "name": "akari-colours", "displayName": "Akari", "description": "The colours of the Akari desktop shell. They change with it.",
  "publisher": "akari", "version": "1.0.0", "license": "MIT", "engines": { "vscode": "^1.70.0" }, "categories": ["Themes"],
  "contributes": { "themes": [{ "id": "Akari", "label": "Akari", "uiTheme": "vs-dark", "path": "./themes/akari.json", "_watch": true }] }
}
J
      if (cd "$work" && bsdtar --format zip -cf akari.vsix extension) && "$cmd" --install-extension "$work/akari.vsix" --force > "$state/$cmd.log" 2>&1; then touch "$state/$cmd"; fi
      rm -rf "$work"
      [ -e "$state/$cmd" ] || continue
      # Picks the theme, unless you already chose one.
      for user in "Code" "Code - OSS" "VSCodium"; do
        case $user in "Code") dir=.vscode ;; *) dir=.vscode-oss ;; esac
        compgen -G "$HOME/$dir/extensions/akari.akari-colours-*" > /dev/null || continue
        [ "$user" = VSCodium ] && [ "$cmd" != codium ] && continue
        [ "$user" = "Code - OSS" ] && [ "$cmd" != code ] && continue
        user=$conf/$user/User/settings.json; mkdir -p "${user%/*}"
        if [ -z "$(tr -d '{}[:space:]' 2> /dev/null < "$user")" ]; then printf '{\n  "workbench.colorTheme": "Akari"\n}\n' > "$user"
        elif ! grep -q '"workbench.colorTheme"' "$user" && head -n 1 "$user" | grep -q '^[[:space:]]*{'; then
          cp "$user" "$user.akari-backup"; sed -i '1s/{/{\n  "workbench.colorTheme": "Akari",/' "$user"
        fi
      done
    fi
  done
  for dir in "$HOME"/.vscode/extensions/akari.akari-colours-* "$HOME"/.vscode-oss/extensions/akari.akari-colours-*; do
    [ -d "$dir/themes" ] || continue
    cmp -s "$from/code.json" "$dir/themes/akari.json" || cat "$from/code.json" > "$dir/themes/akari.json"
  done
}

# ---- Spotify: a Spicetify theme. Spicetify has to be set up already
spice=$(command -v spicetify || echo "$HOME/.spicetify/spicetify")
get() { "$spice" config "$1" 2> /dev/null | tail -n 1; }
paint_spotify() {
  local dir=$conf/spicetify/Themes/Akari k
  if [ ! -x "$spice" ] || ! grep -Eq '^version *= *[^ ]' "$conf/spicetify/config-xpui.ini" 2> /dev/null; then
    say "Spotify keeps its colours" "Set up Spicetify first, with: spicetify backup apply"; return 1
  fi
  mkdir -p "$dir"
  if [ "$(get current_theme)" = Akari ] && [ -e "$state/spotify" ]; then
    cmp -s "$from/spotify.ini" "$dir/color.ini" && return
    cp "$from/spotify.ini" "$dir/color.ini"; "$spice" -q -n refresh > "$state/spotify.log" 2>&1; return
  fi
  # What was there before, for spotify-off.
  for k in current_theme color_scheme inject_css replace_colors inject_theme_js; do echo "$k=$(get $k)"; done > "$state/spotify"
  cp "$from/spotify.ini" "$dir/color.ini"; echo "/* Akari's colours are in color.ini. */" > "$dir/user.css"
  cat > "$dir/theme.js" << 'J'
// Reads Akari's colours again when they change, so Spotify doesn't have to restart.
(() => {
  let last = "", style
  async function look() {
    if (document.hidden) return
    try {
      const css = await (await fetch("/colors.css?" + Date.now(), { cache: "no-store" })).text()
      if (css === last || !css.includes("--spice-main")) return
      last = css
      if (!style) { style = document.createElement("style"); style.id = "akari-colours" }
      style.textContent = css; document.body.append(style)
    } catch (e) {}
  }
  look(); setInterval(look, 10000); document.addEventListener("visibilitychange", look)
})()
J
  if "$spice" config current_theme Akari color_scheme Akari inject_css 1 replace_colors 1 inject_theme_js 1 > "$state/spotify.log" 2>&1 && "$spice" -n apply >> "$state/spotify.log" 2>&1; then
    pgrep -x spotify > /dev/null && say "Spotify has your colours" "Restart Spotify once to see them"
  else back; say "Spotify keeps its colours" "Spicetify couldn't change it. See $state/spotify.log"; return 1; fi
}
back() {
  local k v args=()
  [ -e "$state/spotify" ] || return 0
  while IFS='=' read -r k v; do args+=("$k" "$v"); done < "$state/spotify"
  "$spice" config "${args[@]}" >> "$state/spotify.log" 2>&1; rm -f "$state/spotify"
}
paint_spotify_off() {
  [ -e "$state/spotify" ] || return 0
  if [ "$(get current_theme)" != Akari ]; then rm -f "$state/spotify"; return; fi      # you picked another one since
  back; "$spice" -n apply >> "$state/spotify.log" 2>&1
  pgrep -x spotify > /dev/null && say "Spotify has its old colours back" "Restart Spotify once to see them"
}
case $1 in
  code) paint_code ;;
  spotify) paint_spotify ;;
  spotify-off) paint_spotify_off ;;
  *) echo "paint.sh code | spotify | spotify-off" >&2; exit 2 ;;
esac
