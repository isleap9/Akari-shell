#!/usr/bin/env bash
# Installs the Akari shell on Arch Linux. Safe to run again after a git pull.
# On the Arch ISO it installs the whole system instead: see arch/setup.sh.
# Links this folder into ~/.config/quickshell/akari, so a git pull updates the shell.
# Anything it has to move is kept next to the original as <name>.bak-<date>.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# --- started without the rest of the repo, or on the ISO ---
repo="${AKARI_REPO:-https://github.com/isleap9/Akari-shell}"
branch="${AKARI_BRANCH:-main}"
if [ ! -e "$here/shell/shell.qml" ]; then
  if [ -d /run/archiso ]; then   # no git there, and little room
    here="$(mktemp -d)"
    curl -fL "$repo/archive/refs/heads/$branch.tar.gz" | tar -xz --strip-components=1 -C "$here"
  else
    here="$HOME/.local/share/akari-shell"
    if [ ! -d "$here" ]; then
      command -v git >/dev/null || sudo pacman -S --needed git
      git clone -b "$branch" "$repo" "$here"
    fi
    exec bash "$here/install.sh"
  fi
fi
if [ -d /run/archiso ] && [ -z "${AKARI_AUTO:-}" ]; then exec bash "$here/arch/setup.sh"; fi
source "$here/arch/ui.sh"

# arch/setup.sh has asked everything already, and sets AKARI_AUTO=1, AKARI_APPS and AKARI_GAMES.
# Apps and games then only go on the list AKARI_LATER, and arch/apps.sh installs them after the first start.
auto="${AKARI_AUTO:-}"
quiet=(); if [ "$auto" ]; then quiet=(--noconfirm); fi
conf="${XDG_CONFIG_HOME:-$HOME/.config}"
# AKARI_AUTO is only set by arch/setup.sh, which is always a fresh system.
# People updating an existing install have settings.json, so they never see Akari Hello pop up.
hello_once=no
if [ ! -e "$conf/akari/settings.json" ] || [ -n "$auto" ]; then hello_once=yes; fi
sure() {   # sure "Question" [answer when nobody is there]
  local a
  if [ "$auto" ]; then a="${2:-yes}"; echo "$1 $a"
  elif [ -t 0 ] && [ -t 1 ]; then ui_sure "$1"; return
  else read -rp "$1 [y/N] " a || a=n; fi
  [[ "$a" == [yY]* ]]
}
stamp="$(date +%F-%H%M%S)"
keep() { mv "$1" "$1.bak-$stamp"; echo "Kept $1 as $1.bak-$stamp"; }

if [ -z "$auto" ]; then ui_banner "The Akari desktop, for Arch Linux and Hyprland"; fi

# --- packages ---
ui_say "Packages"
want=(hyprland quickshell sddm qt6-svg qt6-imageformats qt6-wayland hyprlock hypridle hyprsunset
  xdg-desktop-portal-hyprland xdg-desktop-portal-gtk pipewire pipewire-pulse pipewire-alsa pipewire-jack wireplumber networkmanager
  nm-connection-editor bluez upower power-profiles-daemon kitty grim slurp wl-clipboard papirus-icon-theme
  noto-fonts ttf-jetbrains-mono-nerd hyprshot hyprpicker cliphist unicode-emoji noto-fonts-emoji brightnessctl playerctl pciutils curl gtk3 adw-gtk-theme xdg-utils
  cava ddcutil gpu-screen-recorder tesseract tesseract-data-eng zbar pacman-contrib btop libnotify
  qt6-multimedia qt6-multimedia-ffmpeg ffmpeg easyeffects translate-shell songrec jq zenity)   # visualiser, monitor brightness, recording, text and QR codes, updates, processes, video wallpapers and mirror, equaliser, translating, finding songs, choosing your picture
if command -v pacman >/dev/null; then
  need=(); skip=()
  for p in "${want[@]}"; do
    pacman -Qi "$p" >/dev/null 2>&1 && continue
    if pacman -Si "$p" >/dev/null 2>&1; then need+=("$p"); else skip+=("$p"); fi
  done
  if ((${#need[@]})); then
    echo "Missing packages: ${need[*]}"
    if sure "Install them with pacman now?"; then sudo pacman -S --needed "${quiet[@]}" "${need[@]}"; else echo "Skipped. Later: sudo pacman -S --needed ${need[*]}"; fi
  fi
  if ((${#skip[@]})); then echo "Not in your repositories, check with yay -Ss: ${skip[*]}"; fi
else
  echo "pacman isn't here, so install these yourself: ${want[*]}"
fi

# --- apps, gaming and driver --- (optional: what the default shortcuts and dock open, Steam, and NVIDIA)
get=(); later=()
offer() {   # offer "Name" answer package...: asks only about what is missing
  local name="$1" answer="$2" miss; shift 2
  mapfile -t miss < <(pacman -T "$@" || true)
  if ((${#miss[@]} == 0)); then return; fi
  echo "$name: ${miss[*]}"
  if ! sure "Install these too?" "$answer"; then return; fi
  if [ "${AKARI_LATER:-}" ] && [ "$name" != "NVIDIA driver" ]; then later+=("${miss[@]}"); else get+=("${miss[@]}"); fi
}
multilib() { grep -q '^\[multilib\]' /etc/pacman.conf; }
has_gpu() {   # has_gpu 0x10de: is there a graphics card from this maker
  local d
  for d in /sys/bus/pci/devices/*; do
    if [[ "$(cat "$d/vendor")" == "$1" && "$(cat "$d/class")" == 0x03* ]]; then return 0; fi
  done
  return 1
}
# RTX 50 cards need the open modules. nvidia-open fits only the stock kernel, any other one builds them with DKMS.
driver() {
  local kernels
  kernels="$(cat /usr/lib/modules/*/pkgbase 2>/dev/null | sort -u || true)"
  if [ "${kernels:-linux}" = linux ]; then echo nvidia-open; else echo nvidia-open-dkms; sed 's/$/-headers/' <<<"$kernels"; fi
  printf '%s\n' nvidia-utils nvidia-settings libva-nvidia-driver
  if multilib; then echo lib32-nvidia-utils; fi
}
ui_say "Apps, games and drivers"
if command -v pacman >/dev/null; then
  if ! multilib && grep -q '^#\[multilib\]' /etc/pacman.conf; then
    if sure "Turn on the multilib repository? Steam and games need it." "${AKARI_GAMES:-}"; then
      sudo cp /etc/pacman.conf "/etc/pacman.conf.bak-$stamp"
      sudo sed -i '/^#\[multilib\]/,/^#Include/s/^#//' /etc/pacman.conf
      echo "Kept the old file as /etc/pacman.conf.bak-$stamp"
    fi
  fi
  offer "Apps" "${AKARI_APPS:-}" google-chrome visual-studio-code-bin discord spotify thunar gvfs thunar-volman tumbler firefox
  # Steam, Wine for other Windows games, the 32-bit Vulkan and sound libraries, an overlay, and fonts games expect.
  games=(steam gamemode lib32-gamemode mangohud lib32-mangohud gamescope wine winetricks protontricks umu-launcher
    vulkan-icd-loader lib32-vulkan-icd-loader vulkan-tools lib32-pipewire lib32-libpulse lib32-alsa-plugins
    ttf-liberation wqy-zenhei)
  # Named here, because pacman would pick any maker's driver by itself.
  if has_gpu 0x1002; then games+=(lib32-vulkan-radeon); fi
  if has_gpu 0x8086; then games+=(lib32-vulkan-intel); fi
  if multilib; then offer "Gaming" "${AKARI_GAMES:-}" "${games[@]}"; else echo "Steam and gaming are left out, because multilib is off."; fi
  if has_gpu 0x10de && [ -n "$(pacman -T NVIDIA-MODULE || true)" ]; then   # a driver that is already there stays
    mapfile -t drv < <(driver)
    offer "NVIDIA driver" yes "${drv[@]}"
  fi
  if ((${#later[@]})); then printf '%s\n' "${later[@]}" > "$AKARI_LATER"; fi
  if ((${#get[@]})) && [ "$auto" ]; then   # only the driver is left, and that isn't in the AUR
    sudo pacman -Syu --needed --noconfirm "${get[@]}" || echo "That didn't install. Later: sudo pacman -Syu --needed ${get[*]}"
  elif ((${#get[@]})); then
    echo "This updates the whole system too, and some apps come from the AUR."
    if ! command -v yay >/dev/null; then
      echo "Installing yay, for the AUR"
      tmp="$(mktemp -d)"
      if ! { sudo pacman -Syu --needed git base-devel && git clone https://aur.archlinux.org/yay-bin.git "$tmp/yay-bin" && (cd "$tmp/yay-bin" && makepkg -si); }; then echo "Couldn't install yay."; fi
      rm -rf "$tmp"
    fi
    if ! command -v yay >/dev/null || ! yay -Syu --needed "${get[@]}"; then
      echo "That didn't finish, so the rest goes on without it. Later: yay -Syu --needed ${get[*]}"
    fi
  fi
fi

# --- fonts ---
ui_say "Fonts"
fonts="${XDG_DATA_HOME:-$HOME/.local/share}/fonts/akari"
mkdir -p "$fonts"
font() {
  if [ -s "$fonts/$1" ]; then return; fi
  echo "Downloading $1"
  if curl -fL --progress-bar -o "$fonts/$1.part" "$2"; then mv "$fonts/$1.part" "$fonts/$1"; else echo "Couldn't download it. Get it from $2"; fi
}
sym="https://raw.githubusercontent.com/google/material-design-icons/master/variablefont"
for s in Rounded Outlined Sharp; do font "MaterialSymbols$s.ttf" "$sym/MaterialSymbols$s%5BFILL,GRAD,opsz,wght%5D.ttf"; done
font GoogleSans.ttf "https://raw.githubusercontent.com/google/fonts/main/ofl/googlesans/GoogleSans%5BGRAD,opsz,wght%5D.ttf"
if command -v fc-cache >/dev/null; then fc-cache -f "$fonts"; fi

# --- the shell ---
ui_say "The shell and its settings"
qs="$conf/quickshell"
# A shell.qml directly in ~/.config/quickshell (like the old isleap-shell link) hides every named config.
if [ -L "$qs" ] || [ -e "$qs/shell.qml" ]; then keep "$qs"; fi
mkdir -p "$qs" "$conf/hypr" "$conf/kitty" "$HOME/Pictures/Wallpapers"
if [ "$(readlink -f "$qs/akari" 2>/dev/null || true)" != "$here/shell" ]; then
  if [ -e "$qs/akari" ] || [ -L "$qs/akari" ]; then keep "$qs/akari"; fi
  ln -s "$here/shell" "$qs/akari"
fi

# --- Hyprland --- (left alone once this config is in place, so your own lines stay)
hl="$conf/hypr/hyprland.lua"
# True for a hyprland.lua from an earlier version of this repo that nobody has edited.
untouched() {
  local c mine
  mine="$(git -C "$here" hash-object "$hl" 2>/dev/null)" || return 1
  for c in $(git -C "$here" rev-list HEAD -- hypr/hyprland.lua 2>/dev/null); do
    if [ "$(git -C "$here" rev-parse "$c:hypr/hyprland.lua" 2>/dev/null)" = "$mine" ]; then return 0; fi
  done
  return 1
}
if ! grep -qs 'require("modules\.' "$hl"; then
  if grep -qs 'require("akari")' "$hl" && ! untouched; then
    echo "Your hyprland.lua has lines of your own, so it stays one file. To split it: move it away, run this again, and put your lines in $conf/hypr/custom.lua."
  else
    if [ -e "$hl" ] || [ -L "$hl" ]; then keep "$hl"; fi
    cp "$here/hypr/hyprland.lua" "$hl"
  fi
fi
if grep -q 'require("modules\.' "$hl"; then
  mkdir -p "$conf/hypr/modules"
  for f in "$here"/hypr/modules/*.lua "$here/hypr/custom.lua"; do
    to="$conf/hypr/${f#"$here/hypr/"}"
    [ -e "$to" ] || cp "$f" "$to"
  done
fi
[ -e "$conf/hypr/akari.lua" ] || echo "-- Written by Akari's settings." > "$conf/hypr/akari.lua"

# --- Kitty ---
touch "$conf/kitty/kitty.conf"
grep -q '^include akari.conf' "$conf/kitty/kitty.conf" || printf '\ninclude akari.conf\n' >> "$conf/kitty/kitty.conf"
link() {
  [ "$(readlink -f "$2" 2>/dev/null || true)" = "$1" ] && return
  if [ -e "$2" ] || [ -L "$2" ]; then keep "$2"; fi
  ln -s "$1" "$2"
}
link "$here/kitty/akari-look.conf" "$conf/kitty/akari-look.conf"
grep -q '^include akari-look.conf' "$conf/kitty/kitty.conf" || printf 'include akari-look.conf\n' >> "$conf/kitty/kitty.conf"

# --- terminal apps --- (left alone if you already have an xdg-terminal-exec)
if ! command -v xdg-terminal-exec >/dev/null; then
  mkdir -p "$HOME/.local/bin"
  link "$here/bin/xdg-terminal-exec" "$HOME/.local/bin/xdg-terminal-exec"
fi

# --- command line tool ---
mkdir -p "$HOME/.local/bin"
link "$here/bin/akari" "$HOME/.local/bin/akari"

# --- skills for AI agents --- (only if you use one of them)
if [ "$("$here/bin/akari" ai agents)" ] && "$here/bin/akari" skills list | grep -q missing; then
  if sure "Teach Claude Code and OpenCode about Akari, with skills in ~/.claude/skills?"; then "$here/bin/akari" skills install; fi
fi

# --- fastfetch --- (left alone if you have your own config)
mkdir -p "$conf/fastfetch"
[ -e "$conf/fastfetch/config.jsonc" ] || link "$here/fastfetch/config.jsonc" "$conf/fastfetch/config.jsonc"

# --- fish --- (only if you use it)
if command -v fish >/dev/null; then
  mkdir -p "$conf/fish/completions"
  link "$here/fish/akari.fish" "$conf/fish/akari.fish"
  link "$here/fish/completions/akari.fish" "$conf/fish/completions/akari.fish"
  touch "$conf/fish/config.fish"
  grep -q 'akari.fish' "$conf/fish/config.fish" || printf '\n# The Akari prompt. Remove this line to go back.\nsource (status dirname)/akari.fish\n' >> "$conf/fish/config.fish"
fi

if command -v systemctl >/dev/null; then
  if sure "Turn on NetworkManager, Bluetooth and power profiles?"; then for s in NetworkManager bluetooth power-profiles-daemon; do sudo systemctl enable --now "$s" || true; done; fi
fi

# --- login screen (SDDM, needs sudo) ---
ui_say "Login screen"
theme=/usr/share/sddm/themes/akari
if command -v sddm >/dev/null; then
  echo "Setting up the login screen. This needs your password."
  sudo install -d "$theme/fonts"
  sudo install -m644 "$here/sddm/Main.qml" "$here/sddm/metadata.desktop" "$here/sddm/theme.conf" "$here/sddm/Forms.js" "$theme/"
  for f in GoogleSans MaterialSymbolsRounded; do if [ -s "$fonts/$f.ttf" ]; then sudo install -m644 "$fonts/$f.ttf" "$theme/fonts/"; fi; done
  # The shell writes its colours and wallpaper here, because SDDM can't read your home folder.
  sudo install -d -m755 -o "$(id -un)" -g "$(id -gn)" /var/lib/akari
  sudo ln -sfn /var/lib/akari/login.conf "$theme/theme.conf.user"
  sudo install -d /etc/sddm.conf.d
  printf '[Theme]\nCurrent=akari\n' | sudo tee /etc/sddm.conf.d/zz-akari.conf >/dev/null
  if grep -qsE '^Current=.' /etc/sddm.conf; then echo "Note: /etc/sddm.conf also sets a theme and wins. Remove its Current= line."; fi
  now="$(basename "$(readlink /etc/systemd/system/display-manager.service 2>/dev/null || true)")"
  if [ "$now" != sddm.service ]; then
    sudo systemctl enable --force sddm.service
    if [ -n "$now" ]; then echo "SDDM replaces $now from the next restart. To go back: sudo systemctl enable --force $now"; fi
  fi
else
  echo "SDDM isn't installed, so the login screen was skipped. Install sddm and run this again."
fi

if [ "$hello_once" = yes ]; then
  state="${XDG_STATE_HOME:-$HOME/.local/state}"
  mkdir -p "$state/akari"
  : > "$state/akari/hello"
fi

ui_say "Done"
echo "Put pictures in ~/Pictures/Wallpapers, then restart and log in to Hyprland."
echo "Type 'akari help' to control the shell from a terminal."
echo "Super+Space: launcher   Super+Comma: settings   Super+X: quick settings"
