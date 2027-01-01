#!/usr/bin/env bash
# The files behind websites as apps (Web.qml). Each one is a launcher entry of its own, and what Akari needs to know about it
# stands in that entry too. Only entries with the X-Akari-Site line are ever read, changed or removed here.
#   web.sh list                 all of them, as JSON
#   web.sh save <id> <JSON>     writes one: name, url, host, exec, class, browser, profile, picture, ink and paper (of its first icon)
#   web.sh icon <id>            gets its icon from the picture you chose, or else from the site
#   web.sh remove <id>...
set -uo pipefail
shopt -s nullglob
data=${XDG_DATA_HOME:-$HOME/.local/share}
apps=$data/applications
icons=$data/akari/sites
mkdir -p "$apps" "$icons"

line() { sed -n "s/^$2=//p" "$1" | head -n 1; }
mine() { [[ $1 =~ ^akari-site-[a-z0-9-]+$ && -f $apps/$1.desktop && ! -L $apps/$1.desktop ]] && grep -q '^X-Akari-Site=' "$apps/$1.desktop"; }
lock() { exec 9>"$icons/.lock"; flock 9; }

list() {
  local f
  for f in "$apps"/akari-site-*.desktop; do
    mine "$(basename "$f" .desktop)" || continue
    jq -Rsc --arg id "$(basename "$f" .desktop)" '
      (split("\n") | map(select(test("^[A-Za-z-]+=")) | {key: sub("=.*"; ""), value: sub("^[^=]*="; "")}) | reverse | from_entries) as $d
      | {id: $id, name: ($d.Name | gsub("\\\\\\\\"; "\\")), url: $d["X-Akari-Site"], icon: ($d.Icon // ""), class: ($d.StartupWMClass // ""),
         browser: ($d["X-Akari-Browser"] // ""), profile: ($d["X-Akari-Profile"] // ""), picture: ($d["X-Akari-Picture"] // "")}' "$f"
  done | jq -sc .
}

# An icon to start with: the first letter of its name.
letter() {
  local out=$icons/$1-letter-$RANDOM.svg
  jq -rn --argjson s "$2" '$s | "<svg xmlns=\"http://www.w3.org/2000/svg\" viewBox=\"0 0 256 256\"><rect width=\"256\" height=\"256\" rx=\"64\" fill=\"\(.paper)\"/><text x=\"128\" y=\"178\" font-family=\"sans-serif\" font-weight=\"bold\" font-size=\"144\" text-anchor=\"middle\" fill=\"\(.ink)\">\(.name[0:1] | ascii_upcase | @html)</text></svg>"' > "$out"
  printf '%s' "$out"
}

save() {
  local id=$1 f=$apps/$1.desktop icon="" old=""
  [[ $id =~ ^akari-site-[a-z0-9-]+$ ]] || return 1
  lock
  if [[ -e $f || -L $f ]]; then
    mine "$id" || return 1
    icon=$(line "$f" Icon)
  fi
  # A letter follows the name.
  if [[ -z $icon || $icon == "$icons/$id-letter-"* || ! -f $icon ]]; then old=$icon; icon=$(letter "$id" "$2"); fi
  jq -rn --argjson s "$2" --arg icon "$icon" '
    def flat: gsub("[[:cntrl:]]"; " ");
    def text: flat | gsub("\\\\"; "\\\\");
    def arg: "\"" + (flat | gsub("(?<c>[\"`$\\\\])"; "\\\\\(.c)") | gsub("%"; "%%")) + "\"";
    $s | "[Desktop Entry]", "Version=1.5", "Type=Application",
    "Name=\(.name | text)", "Comment=\(.host | text)",
    "Exec=\(.exec | arg) \("--profile-directory=" + .profile | arg) \("--app=" + .url | arg)",
    "Icon=\($icon)", "Terminal=false", "Categories=Network;", "StartupWMClass=\(.class | text)",
    "X-Akari-Site=\(.url | flat)", "X-Akari-Browser=\(.browser | flat)", "X-Akari-Profile=\(.profile | flat)", "X-Akari-Picture=\(.picture | flat)"' \
    > "$icons/$id.new" && mv -f "$icons/$id.new" "$f" || return 1
  if [[ $old == "$icons/"* ]]; then rm -f -- "$old"; fi
}

get() { curl -fsSL --proto =http,https --proto-redir =http,https --max-time 12 --max-filesize 8000000 --compressed -A "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36" "$@" 2>/dev/null; }

# A link in a page, from the page's own address ($1).
full() {
  local root; root=$(grep -oE '^https?://[^/?#]+' <<<"$1")
  case $2 in
    http://* | https://*) printf '%s' "$2" ;;
    //*) printf '%s' "${1%%:*}:$2" ;;
    /*) printf '%s' "$root$2" ;;
    data:* | "") return 1 ;;
    *) local page=${1%%[?#]*}; [[ $page == "$root" ]] && page+=/; printf '%s' "${page%/*}/$2" ;;
  esac
}
attr() { grep -oiE "[[:space:]]$2[[:space:]]*=[[:space:]]*(\"[^\"]*\"|'[^']*'|[^[:space:]>]+)" <<<"$1" | head -n 1 | sed -E "s/^[^=]*=[[:space:]]*//; s/^[\"']//; s/[\"']\$//; s/&amp;/\&/g"; }

# Every icon a page offers: "how good, address". Bigger is better up to 512, and what was made for a home screen wins over a drawing.
offers() {
  local page=$1 url tag rel href size base man
  url=$(get -o "$2/page" -w '%{url_effective}' "$page") || url=""
  if [[ -n $url ]]; then
    base=$(tr '\n\r\t' '   ' < "$2/page" | grep -oiE '<base [^>]*>' | head -n 1); base=$(full "$url" "$(attr "$base" href)") || base=$url
    while read -r tag; do
      rel=$(attr "$tag" rel | tr '[:upper:]' '[:lower:]'); href=$(full "$base" "$(attr "$tag" href)") || continue
      size=$(attr "$tag" sizes | grep -oE '[0-9]+' | sort -n | tail -n 1)
      case " $rel " in
        *" manifest "*)
          if get -o "$2/manifest" "$href"; then
            man=$href
            while IFS=$'\t' read -r size tag; do if tag=$(full "$man" "$tag"); then printf '%s %s\n' "$size" "$tag"; fi; done < <(jq -r '
              .icons[]? | select(.src) | ((.sizes // "") | [scan("[0-9]+") | tonumber] | max // (if (.sizes // "") == "any" then 300 else 64 end)) as $n
              | [(if $n > 512 then 500 else $n end) - (if (.purpose // "any") | test("any") then 0 else 400 end), .src] | @tsv' "$2/manifest" 2>/dev/null)
          fi ;;
        *" apple-touch-icon "* | *" apple-touch-icon-precomposed "*) printf '%s %s\n' "${size:-170}" "$href" ;;
        *" mask-icon "*) ;;
        *" icon "*) if [[ ${href%%[?#]*} == *.svg ]]; then size=260; fi; printf '%s %s\n' "${size:-40}" "$href" ;;
      esac
    done < <(tr '\n\r\t' '   ' < "$2/page" | grep -oiE '<link [^>]*>')
  fi
}

# Any picture becomes a PNG of at most 256 pixels, with its name made from what is in it: programs remember icons by their name.
adopt() {
  local id=$1 from=$2 tmp=$3 out as=() fit="scale='min(256,iw)':'min(256,ih)':force_original_aspect_ratio=decrease:flags=lanczos,format=rgba"
  # FFmpeg takes the format from what is inside, and may only open this one file.
  if head -c 2000 "$from" | grep -qi '<svg'; then as=(-f svg_pipe -width 256 -height 256 -keep_ar 1); fi
  ffmpeg -v error -nostdin -y -protocol_whitelist file "${as[@]}" -i "$from" -frames:v 1 -vf "$fit" -f apng "$tmp/icon.png" </dev/null 2>/dev/null || return 1
  [[ -s $tmp/icon.png ]] || return 1
  lock
  mine "$id" || return 1        # removed meanwhile
  out=$icons/$id-$(sha1sum "$tmp/icon.png" | cut -c1-10).png
  mv -f "$tmp/icon.png" "$out"
  local old; old=$(line "$apps/$id.desktop" Icon)
  [[ $old == "$out" ]] && return 0
  sed "s|^Icon=.*|Icon=$out|" "$apps/$id.desktop" > "$icons/$id.new" && mv -f "$icons/$id.new" "$apps/$id.desktop"
  if [[ $old == "$icons/$id-"* ]]; then rm -f -- "$old"; fi
}

icon() {
  local id=$1 url picture n link root
  mine "$id" || return 1
  tmp=$(mktemp -d); trap 'rm -rf -- "$tmp"' EXIT      # not local: the trap runs after this function
  url=$(line "$apps/$id.desktop" X-Akari-Site); picture=$(line "$apps/$id.desktop" X-Akari-Picture)
  if [[ $picture == http://* || $picture == https://* ]]; then
    get -o "$tmp/picture" "$picture" && adopt "$id" "$tmp/picture" "$tmp"
    return
  elif [[ -n $picture ]]; then
    [[ $picture == "~/"* ]] && picture=$HOME/${picture#"~/"}
    [[ -f $picture ]] && adopt "$id" "$picture" "$tmp"
    return
  fi
  root=$(grep -oE '^https?://[^/?#]+' <<<"$url")
  offers "$url" "$tmp" > "$tmp/offers"
  printf '%s\n' "120 $root/apple-touch-icon.png" "36 $root/favicon.ico" >> "$tmp/offers"
  while read -r n link; do
    if get -o "$tmp/try" "$link" && adopt "$id" "$tmp/try" "$tmp"; then return 0; fi
  done < <(sort -t ' ' -k1,1nr -s "$tmp/offers" | head -n 12)
  return 1
}

remove() {
  local id f
  lock
  for id in "$@"; do
    mine "$id" || continue
    rm -f -- "$apps/$id.desktop"
    for f in "$icons/$id"-letter-*.svg "$icons/$id"-??????????.png; do rm -f -- "$f"; done
  done
}

case ${1:-} in
  list) list ;;
  save | icon) "$@" ;;
  remove) "$@" ;;
  *) echo "usage: web.sh list | save <id> <JSON> | icon <id> | remove <id>..." >&2; exit 2 ;;
esac
