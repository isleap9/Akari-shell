#!/usr/bin/env bash
# Shared optional-package catalogue, multilib and yay helpers for install.sh and bin/akari.
# Sourced, never run.
HELLO_EXTRAS="${HELLO_EXTRAS:-$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/extras.json}"
HELLO_PACMAN_CONF="${HELLO_PACMAN_CONF:-/etc/pacman.conf}"
HELLO_PACMAN_LOCK="${HELLO_PACMAN_LOCK:-/var/lib/pacman/db.lck}"

# A package is installed if pacman knows it by that exact name.
hello_pkg_installed() {
  command -v pacman >/dev/null 2>&1 || return 1
  pacman -Qq -- "$1" >/dev/null 2>&1
}

# Prints the names of the packages that are installed, as a JSON array.
hello_installed_json() {
  local -a names=() found=()
  if (($#)); then
    mapfile -t names < <(printf '%s\n' "$@" | jq -Rrs 'split("\n") | map(select(length > 0)) | unique[]')
    if command -v pacman >/dev/null 2>&1; then
      mapfile -t found < <(pacman -Qq -- "${names[@]}" 2>/dev/null || true)
    fi
  fi
  if ((${#found[@]})); then
    printf '%s\n' "${found[@]}" | jq -Rsc 'split("\n") | map(select(length > 0)) | unique'
  else
    printf '[]\n'
  fi
}

# Graphics-card makers that are present, as a JSON array of PCI vendor ids.
hello_vendors_json() {
  local d vendor class
  {
    for d in /sys/bus/pci/devices/*; do
      [ -r "$d/class" ] && [ -r "$d/vendor" ] || continue
      IFS= read -r class < "$d/class" || continue
      [[ $class == 0x03* ]] || continue
      IFS= read -r vendor < "$d/vendor" || continue
      printf '%s\n' "$vendor"
    done
  } | jq -Rsc 'split("\n") | map(select(length > 0)) | unique'
}

# The catalogue with this PC's hardware packages added and every package checked.
hello_catalog_json() {
  local vendors have_if resolve pkgs have
  local -a names=()
  vendors="$(hello_vendors_json)"
  mapfile -t names < <(jq -r '[.groups[].hardware[]?.ifInstalled // empty] | unique[]' "$HELLO_EXTRAS")
  have_if="$(hello_installed_json "${names[@]}")"
  resolve='
    def resolved:
      [ (.packages // [])[],
        ((.items // [])[] | resolved)[],
        (.hardware[]? | . as $h
          | select(($vendors | index($h.vendor)) != null
              and (($h.ifInstalled // "") == "" or ($have_if | index($h.ifInstalled // "")) != null))
          | $h.packages[]) ]
      | unique;
    [.groups[] | resolved] | flatten | unique
  '
  pkgs="$(jq -c --argjson vendors "$vendors" --argjson have_if "$have_if" "$resolve" "$HELLO_EXTRAS")"
  mapfile -t names < <(jq -r '.[]' <<<"$pkgs")
  have="$(hello_installed_json "${names[@]}")"
  jq --argjson vendors "$vendors" --argjson have_if "$have_if" --argjson have "$have" '
    def resolved:
      [ (.packages // [])[],
        ((.items // [])[] | resolved)[],
        (.hardware[]? | . as $h
          | select(($vendors | index($h.vendor)) != null
              and (($h.ifInstalled // "") == "" or ($have_if | index($h.ifInstalled // "")) != null))
          | $h.packages[]) ]
      | unique;
    def annotate:
      . as $x | ($x | resolved) as $p
      | . + { packages: $p, missing: [$p[] | . as $name | select(($have | index($name)) == null)] }
      | . + { installed: ((.missing | length) == 0) };
    { groups: [.groups[] | . as $g
      | (($g.items // []) | map(annotate)) as $items
      | ($g | annotate)
      | . + (if ($g | has("items")) then { items: $items } else {} end)] }
  ' "$HELLO_EXTRAS"
}

hello_multilib_on() {
  grep -q '^[[:space:]]*\[multilib\]' "$HELLO_PACMAN_CONF" 2>/dev/null
}

# Asks, backs up pacman.conf and turns on multilib. The caller passes its own question function
# (sure in install.sh, hello_confirm here), so the prompt fits where it is used.
hello_enable_multilib() {
  local ask="${1:-hello_confirm}" stamp backup
  if hello_multilib_on; then return 0; fi
  if hello_busy; then return 1; fi
  if ! grep -q '^#[[:space:]]*\[multilib\]' "$HELLO_PACMAN_CONF" 2>/dev/null; then
    echo "The [multilib] section isn't in $HELLO_PACMAN_CONF, so it can't be turned on here." >&2
    return 1
  fi
  if ! "$ask" "Turn on the multilib repository? Games and their 32-bit libraries need it."; then
    echo "multilib stays off." >&2
    return 1
  fi
  stamp="$(date +%F-%H%M%S)"
  backup="$HELLO_PACMAN_CONF.bak-$stamp"
  if ! sudo cp -- "$HELLO_PACMAN_CONF" "$backup"; then
    echo "Couldn't back up $HELLO_PACMAN_CONF." >&2
    return 1
  fi
  if ! sudo sed -i '/^#\[multilib\]/,/^#Include/s/^#//' "$HELLO_PACMAN_CONF"; then
    echo "Couldn't change $HELLO_PACMAN_CONF. The old file is at $backup." >&2
    return 1
  fi
  if ! hello_multilib_on; then
    echo "multilib still isn't on. The old file is at $backup." >&2
    return 1
  fi
  echo "Kept the old file as $backup"
}

hello_confirm() {
  local answer=n
  if [ -t 0 ]; then
    read -r -p "$1 [y/N] " answer || answer=n
  elif (exec </dev/tty) 2>/dev/null; then
    read -r -p "$1 [y/N] " answer </dev/tty || answer=n
  fi
  [[ $answer == [yY]* ]]
}

hello_has_yay() { command -v yay >/dev/null 2>&1; }

# Offers to install yay-bin as the user, as install.sh does.
hello_ensure_yay() {
  local ask="${1:-hello_confirm}" tmp
  if hello_has_yay; then return 0; fi
  if hello_busy; then return 1; fi
  if ! "$ask" "Install yay, for packages from the AUR?"; then return 1; fi
  echo "Installing yay, for the AUR"
  if ! sudo pacman -Syu --needed git base-devel; then
    echo "Couldn't install git and base-devel for yay." >&2
    return 1
  fi
  tmp="$(mktemp -d)" || return 1
  if ! { git clone https://aur.archlinux.org/yay-bin.git "$tmp/yay-bin" && (cd "$tmp/yay-bin" && makepkg -si); }; then
    echo "Couldn't install yay." >&2
    rm -rf -- "$tmp"
    return 1
  fi
  rm -rf -- "$tmp"
  hash -r 2>/dev/null || true
  if ! hello_has_yay; then
    echo "yay still isn't available." >&2
    return 1
  fi
}

# True when another package job is in the way. Never touches the lock.
hello_busy() {
  if [ -e "$HELLO_PACMAN_LOCK" ]; then
    echo "pacman or yay is already running (lock: $HELLO_PACMAN_LOCK). Wait for it to finish, then run this again." >&2
    return 0
  fi
  if command -v systemctl >/dev/null 2>&1 && systemctl is-active --quiet akari-apps.service 2>/dev/null; then
    echo "akari-apps.service is still installing apps from the old installer. Wait until it finishes, or stop it with: sudo systemctl stop akari-apps.service" >&2
    return 0
  fi
  return 1
}
