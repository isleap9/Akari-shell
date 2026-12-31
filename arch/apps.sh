#!/usr/bin/env bash
# Installs the apps and games picked in arch/setup.sh, after the first start, so the desktop is there sooner.
# setup.sh copies it to /usr/local/lib/akari, where only root can change it. akari-apps.service runs it as root
# until everything is in, also after a restart in between, and then it never runs again.
# Usage: apps.sh <user>. Watch it with: journalctl -fu akari-apps
set -uo pipefail
user="$1"
list=/var/lib/akari-apps/packages
work=/var/cache/akari-apps
id="$(id -u "$user")" || exit 1
[ -s "$list" ] || exit 0
mapfile -t want < "$list"
export SNAP_PAC_SKIP=y   # one snapshot at the end, not two for every step

# A notification on the desktop. It fails while nobody has logged in.
note() {
  runuser -u "$user" -- env DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$id/bus" \
    notify-send -a Akari -i system-software-install "$1" "$2" 2>/dev/null
}
missing() {
  local p
  for p in "${want[@]}"; do pacman -Qq "$p" >/dev/null 2>&1 || echo "$p"; done
}
# The AUR has no ready packages. Building runs as the user, and only the finished package is installed as root.
# So nobody needs sudo without a password for this.
as_user() { runuser -u "$user" -- env -C "$1" HOME="$work" GNUPGHOME="$work/gnupg" LANG=C.UTF-8 "${@:2}"; }
build() {
  local dir="$work/$1" info deps keys k files
  rm -rf "$dir"
  as_user "$work" git clone -q --depth 1 "https://aur.archlinux.org/$1.git" "$dir" || return
  info="$(as_user "$dir" makepkg --printsrcinfo)" || return
  mapfile -t deps < <(sed -nE 's/^\s*(make|check)?depends(_x86_64)? = //p' <<<"$info")
  if ((${#deps[@]})); then mapfile -t deps < <(pacman -T "${deps[@]}"); fi
  if ((${#deps[@]})); then pacman -S --noconfirm --needed --asdeps "${deps[@]}" || return; fi
  mapfile -t keys < <(sed -nE 's/^\s*validpgpkeys = //p' <<<"$info")
  for k in "${keys[@]}"; do   # makepkg itself checks that this is the right key
    curl -fsSL "https://keyserver.ubuntu.com/pks/lookup?op=get&search=0x$k" | as_user "$dir" gpg --batch --import || true
  done
  as_user "$dir" makepkg --config "$work/makepkg.conf" --nodeps --noconfirm || return
  mapfile -t files < <(as_user "$dir" makepkg --config "$work/makepkg.conf" --packagelist)
  pacman -U --noconfirm --needed "${files[@]}"
}

# Wi-Fi may only be there once somebody has logged in and picked a network.
until curl -fsS -o /dev/null --max-time 10 https://archlinux.org; do sleep 5; done
( until note "Installing your apps" "They show up in the launcher one by one. You can use everything else already."; do sleep 3; done ) &
hello=$!

rm -rf "$work"
install -d -o "$user" -g "$user" "$work"
install -d -m700 -o "$user" -g "$user" "$work/gnupg"
# Packing them tightly is wasted work, because they are unpacked right away.
printf 'source /etc/makepkg.conf\nPKGEXT=.pkg.tar\nOPTIONS+=(!debug)\n' > "$work/makepkg.conf"
# Left behind by a power cut in the middle.
if [ -e /var/lib/pacman/db.lck ] && ! pgrep -x 'pacman|yay' >/dev/null; then rm -f /var/lib/pacman/db.lck; fi

for try in 1 2 3; do
  mapfile -t todo < <(missing)
  if ((${#todo[@]} == 0)); then break; fi
  if ((try > 1)); then sleep 20; fi
  pacman -Sy --noconfirm >/dev/null
  aur=(); repo=()
  for p in "${todo[@]}"; do if pacman -Si "$p" >/dev/null 2>&1; then repo+=("$p"); else aur+=("$p"); fi; done
  # The small apps first. Steam and the rest of the games are most of the download.
  if ((${#repo[@]})); then pacman -Su --noconfirm --needed "${repo[@]}"; fi
  for p in "${aur[@]}"; do build "$p" || echo "Couldn't install $p"; rm -rf "${work:?}/$p"; done
done

mapfile -t todo < <(missing)
rm -rf "$work" "$list"
snapper -c root create -c number -d "Apps installed" || true
systemctl disable akari-apps.service
kill "$hello" 2>/dev/null
if ((${#todo[@]})); then
  title="Some apps didn't install"; text="Try them later with: yay -S ${todo[*]}"
else
  title="Your apps are ready"; text="Everything you picked is installed."
fi
echo "$title. $text"
until note "$title" "$text"; do sleep 5; done
