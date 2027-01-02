#!/usr/bin/env bash
# Shared optional-package catalogue, multilib and yay helpers for Akari Hello (bin/akari).
# Sourced, never run.
HELLO_EXTRAS="${HELLO_EXTRAS:-$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/extras.json}"
HELLO_PACMAN_CONF="${HELLO_PACMAN_CONF:-/etc/pacman.conf}"
HELLO_PACMAN_LOCK="${HELLO_PACMAN_LOCK:-/var/lib/pacman/db.lck}"

# True only for an installed package with this exact name, not another package that provides it.
# Used for ifInstalled: nvidia-utils, where an older nvidia-*-utils driver must not match.
hello_pkg_installed() {
  local out
  command -v pacman >/dev/null 2>&1 || return 1
  out="$(pacman -Qq -- "$1" 2>/dev/null || true)"
  grep -qxF -- "$1" <<<"$out"
}

# Prints the installed exact package names from a list, as a JSON array.
hello_exact_installed_json() {
  local p
  local -a found=()
  for p in "$@"; do
    if hello_pkg_installed "$p"; then found+=("$p"); fi
  done
  if ((${#found[@]})); then
    printf '%s\n' "${found[@]}" | jq -Rsc 'split("\n") | map(select(length > 0)) | unique'
  else
    printf '[]\n'
  fi
}

# Prints the requested packages that are not satisfied, as a JSON array.
# pacman -T knows replacements and providers, such as wine-staging satisfying wine.
hello_missing_json() {
  local out
  local -a names=()
  if (($# == 0)); then
    printf '[]\n'
    return 0
  fi
  mapfile -t names < <(printf '%s\n' "$@" | jq -Rrs 'split("\n") | map(select(length > 0)) | unique[]')
  if command -v pacman >/dev/null 2>&1; then
    out="$(pacman -T -- "${names[@]}" 2>/dev/null || true)"
    if [[ -n $out ]]; then
      printf '%s\n' "$out" | jq -Rsc 'split("\n") | map(select(length > 0)) | unique'
      return 0
    fi
    printf '[]\n'
    return 0
  fi
  printf '%s\n' "${names[@]}" | jq -Rsc 'split("\n") | map(select(length > 0)) | unique'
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
  local vendors have_if resolve pkgs missing multilib
  local -a names=()
  vendors="$(hello_vendors_json)"
  mapfile -t names < <(jq -r '[.groups[].hardware[]?.ifInstalled // empty] | unique[]' "$HELLO_EXTRAS")
  have_if="$(hello_exact_installed_json "${names[@]}")"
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
  missing="$(hello_missing_json "${names[@]}")"
  if hello_multilib_on; then multilib=true; else multilib=false; fi
  jq --argjson vendors "$vendors" --argjson have_if "$have_if" --argjson missing "$missing" --argjson multilib "$multilib" '
    def resolved:
      [ (.packages // [])[],
        ((.items // [])[] | resolved)[],
        (.hardware[]? | . as $h
          | select(($vendors | index($h.vendor)) != null
              and (($h.ifInstalled // "") == "" or ($have_if | index($h.ifInstalled // "")) != null))
          | $h.packages[]) ]
      | unique;
    def missing_requires:
      [(.requires // [])[] | . as $r
        | if $r == "multilib" then (if $multilib then empty else $r end) else $r end];
    def annotate:
      . as $x | ($x | resolved) as $p
      | . + { packages: $p,
              missing: [$p[] | . as $name | select(($missing | index($name)) != null)],
              requiresMissing: missing_requires }
      | . + { installed: ((.missing | length) == 0) };
    { multilib: $multilib,
      groups: [.groups[] | . as $g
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
  # The commented header, with or without a space after the #. The check and the edit both use it.
  local header='^#[[:space:]]*\[multilib\][[:space:]]*$'
  if hello_multilib_on; then return 0; fi
  if hello_busy; then return 1; fi
  if ! grep -q "$header" "$HELLO_PACMAN_CONF" 2>/dev/null; then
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
  # Uncomments the header and its first Include, and stops at the next section, commented or not.
  if ! sudo sed -i "/$header/{
      s/^#[[:space:]]*//
      :next
      n
      /^[#[:space:]]*\[/b
      /^[[:space:]]*Include[[:space:]]*=/b
      s/^#[[:space:]]*\(Include[[:space:]]*=\)/\1/
      t
      b next
    }" "$HELLO_PACMAN_CONF"; then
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
  local busy=0
  if command -v systemctl >/dev/null 2>&1 && systemctl is-active --quiet akari-apps.service 2>/dev/null; then
    echo "akari-apps.service is still installing apps from the old installer. Wait until it finishes, or stop it with: sudo systemctl stop akari-apps.service" >&2
    busy=1
  fi
  if [ -e "$HELLO_PACMAN_LOCK" ]; then
    if command -v pgrep >/dev/null 2>&1 && { pgrep -x pacman >/dev/null 2>&1 || pgrep -x yay >/dev/null 2>&1; }; then
      echo "pacman or yay is already running (lock: $HELLO_PACMAN_LOCK). Wait for it to finish, then run this again." >&2
    else
      echo "A package manager lock is left at $HELLO_PACMAN_LOCK, but no pacman or yay is running. If one didn't shut down cleanly, such as after a power cut, remove it yourself with: sudo rm -- $HELLO_PACMAN_LOCK" >&2
    fi
    busy=1
  fi
  ((busy))
}
