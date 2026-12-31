# The look of the installer: a logo, one question at a time, and a progress screen. Sourced, never run.
# install.sh uses the logo, ui_say and ui_sure, which scroll along. arch/setup.sh uses the full screens.
# Only bash and coreutils, because the ISO has no gum. Only characters that the bare console's font has, so no
# rounded corners, check marks or ellipses. Only the 16 colours, so a normal terminal keeps its own.
# Every full screen question sets go to next or back.

uN=$'\e[0m' uB=$'\e[1m' uDim=$'\e[90m' uAcc=$'\e[35m' uRed=$'\e[31m' uOk=$'\e[32m' uSel=$'\e[7;35m'
ui_logo=(
  '▄█████▄  ██   ██  ▄█████▄  ██████▄  ██'
  '██   ██  ██ ▄██▀  ██   ██  ██   ██  ██'
  '███████  █████    ███████  ██████▀  ██'
  '██   ██  ██ ▀██▄  ██   ██  ██ ▀██▄  ██'
  '██   ██  ██   ██  ██   ██  ██   ██  ██'
)
ui_shade=($'\e[95m' $'\e[95m' $'\e[35m' $'\e[35m' $'\e[34m')
if [ "${TERM:-}" != linux ]; then ui_shade[4]=$'\e[35m'; fi   # only ui_open's own blue is a deep purple
_ui=█; if ((${#_ui} != 1)); then export LC_ALL=C.UTF-8; fi   # or bash counts bytes, and nothing lines up

# ---------- what scrolls along ----------
ui_banner() {
  local i
  echo
  for i in "${!ui_logo[@]}"; do printf '  %s%s%s\n' "${ui_shade[i]}" "${ui_logo[i]}" "$uN"; done
  printf '\n  %s%s%s\n' "$uDim" "$1" "$uN"
}
ui_say() { printf '\n%s ■ %s%s%s%s\n' "$uAcc" "$uN" "$uB" "$*" "$uN"; }
# ui_sure "Question": true for yes. The answer is no until you pick yes.
ui_sure() {
  local on=no y n key
  printf '\n %s%s%s\n' "$uB" "$1" "$uN"
  while :; do
    y="$uDim" n="$uDim"
    if [ "$on" = yes ]; then y="$uSel"; else n="$uSel"; fi
    printf '\r\e[K %s  Yes  %s  %s  No  %s   %sarrows, y or n, then Enter%s' "$y" "$uN" "$n" "$uN" "$uDim" "$uN"
    ui_key
    case "$key" in
      left | right | up | down | tab) if [ "$on" = yes ]; then on=no; else on=yes; fi ;;
      y | Y) on=yes ;;
      n | N) on=no ;;
      esc | end) on=no; break ;;
      enter) break ;;
    esac
  done
  printf '\r\e[K %s%s%s\n' "$uAcc" "$on" "$uN"
  [ "$on" = yes ]
}

# ---------- the keyboard ----------
# Puts a name (up, enter, esc, ...) or the character itself in the caller's variable key.
ui_key() {
  local rest="" c
  if ! IFS= read -rsn1 key </dev/tty; then key=end; return 0; fi
  case "$key" in
    '') key=enter ;;
    $'\t') key=tab ;;
    $'\x7f' | $'\b') key=back ;;
    $'\x15') key=wipe ;;
    $'\e')
      # The rest of an arrow key's sequence is there already. Esc on its own has none.
      while IFS= read -rsn1 -t 0.05 c </dev/tty; do rest+="$c"; if [[ "$rest" == [\[O]*[A-Za-z~] ]]; then break; fi; done
      case "$rest" in
        '[A' | OA) key=up ;; '[B' | OB) key=down ;; '[C' | OC) key=right ;; '[D' | OD) key=left ;;
        '[5~') key=pgup ;; '[6~') key=pgdn ;; '') key=esc ;; *) key=other ;;
      esac ;;
    [[:cntrl:]]) key=other ;;
  esac
}

# ---------- the full screen ----------
ui_tty="" go=next ui_error="" ui_at=0 ui_of=0
ui_open() {
  ui_tty="$(stty -g </dev/tty)"
  stty -echo -icanon min 1 </dev/tty
  # The bare console gets the shell's purple. ui_close puts its own colours back.
  if [ "${TERM:-}" = linux ]; then
    printf '\e]P%s' 0141218 1f2b8b5 2b5ccba 3e7c08e 49a82db 5d0bcff 6a5d0da 7e6e0e9 \
      8938f99 9f2b8b5 ab5ccba be7c08e cb0c6ff deaddff ea5d0da fffffff >/dev/tty
  else printf '\e[?1049h' >/dev/tty; fi
  printf '\e[?25l\e[2J' >/dev/tty
}
ui_close() {
  if [ -z "$ui_tty" ]; then return 0; fi
  stty "$ui_tty" </dev/tty || true
  ui_tty=""
  if [ "${TERM:-}" = linux ]; then printf '\e]R\e[0m\e[2J\e[H\e[?25h' >/dev/tty; else printf '\e[0m\e[?25h\e[?1049l' >/dev/tty; fi
}
# A screen is put together in ui_buf and shown in one go, so nothing flickers.
ui_line() { ui_buf+="$ui_pad$1"$'\e[K\n'; ui_used=$((ui_used + 1)); }
ui_begin() {   # ui_begin "Title" "Explanation"
  local size i gap
  size="$(stty size </dev/tty)"
  ui_rows="${size% *}" ui_cols="${size#* }"
  if ((ui_rows < 10 || ui_cols < 20)); then ui_rows=24 ui_cols=80; fi   # a serial console doesn't know
  ui_wide=$((ui_cols - 4 < 76 ? ui_cols - 4 : 76))
  printf -v ui_pad '%*s' $(((ui_cols - ui_wide) / 2)) ''
  ui_buf=$'\e[H' ui_used=0
  # On a big screen everything sits a bit lower.
  for ((i = (ui_rows - 24) / 6; i > 0; i--)); do ui_line ""; done
  if ((ui_rows >= 22 && ui_wide >= 42)); then
    printf -v gap '%*s' $(((ui_wide - ${#ui_logo[0]}) / 2)) ''
    ui_line ""
    for i in "${!ui_logo[@]}"; do ui_line "$gap${ui_shade[i]}${ui_logo[i]}$uN"; done
  fi
  ui_line ""
  if ((ui_of)); then ui_bar "$ui_at" "$ui_of" ""; ui_line ""; fi
  ui_line "$uB$1$uN"
  if [ "$2" ]; then while IFS= read -r i; do ui_line "$uDim$i$uN"; done < <(fold -sw "$ui_wide" <<<"$2"); fi
  ui_line ""
}
ui_bar() {   # ui_bar done all "text on the right"
  local room=$((ui_wide - ${#3} - (${#3} ? 2 : 0))) full on off
  full=$((room * $1 / $2))
  printf -v on '%*s' "$full" ''; printf -v off '%*s' $((room - full)) ''
  ui_line "$uAcc${on// /■}$uDim${off// /─}$uN${3:+  $uDim$3$uN}"
}
ui_show() {   # ui_show "keys at the bottom"
  if [ "$ui_error" ]; then ui_line ""; ui_line "$uRed$ui_error$uN"; fi
  while ((ui_used < ui_rows - 2)); do ui_line ""; done
  printf '%s%s%s%s\e[K\e[J' "$ui_buf" "$ui_pad$uDim" "$1" "$uN" >/dev/tty
}
ui_wait() { ui_begin "$1" "${2:-}"; ui_show ""; }

# ui_list VAR "Title" "Explanation" [find]: one of ui_value, shown as ui_label. Starts on what VAR holds.
# With find, typing narrows the list. ui_about, if set, is a function that prints more about a value.
ui_value=() ui_label=() ui_about=""
ui_list() {
  local key look="" hits rest i at=0 from=0 room text more fresh=yes
  while :; do
    if [ "$fresh" ]; then
      hits=() rest=()   # what starts with the text comes first
      for i in "${!ui_value[@]}"; do
        if [[ "${ui_label[i],,}" == "${look,,}"* ]]; then hits+=("$i"); elif [[ "${ui_label[i],,}" == *"${look,,}"* ]]; then rest+=("$i"); fi
      done
      hits+=("${rest[@]}")
      at=0
      for i in "${!hits[@]}"; do
        if [ "${ui_value[hits[i]]}" = "${look:-${!1}}" ]; then at="$i"; break; fi
      done
      fresh=""
    fi
    ui_begin "$2" "$3"
    if [ "${4:-}" ]; then ui_line "$uAcc>$uN $look$uAcc█$uN"; ui_line ""; fi
    more=()
    if [ "$ui_about" ] && ((${#hits[@]})); then mapfile -t more < <("$ui_about" "${ui_value[hits[at]]}"); fi
    room=$((ui_rows - ui_used - 4 - (${#ui_error} ? 2 : 0)))
    if ((room > 14)); then room=14; fi
    if ((${#more[@]} && room > ${#hits[@]})); then room=${#hits[@]}; fi
    if ((room < 1)); then room=1; fi
    if ((at < from)); then from=$at; elif ((at >= from + room)); then from=$((at - room + 1)); fi
    if ((from > 0 && from + room > ${#hits[@]})); then from=$((${#hits[@]} > room ? ${#hits[@]} - room : 0)); fi
    for ((i = from; i < from + room && i < ${#hits[@]}; i++)); do
      text="${ui_label[hits[i]]}"; printf -v text '%-*s' $((ui_wide - 4)) "${text:0:ui_wide-4}"
      if ((i == at)); then ui_line "$uSel ► $text $uN"; else ui_line "   $text"; fi
    done
    if ((${#hits[@]} == 0)); then ui_line "   ${uDim}Nothing is called that$uN"; fi
    if ((${#hits[@]} > room)); then ui_line "   $uDim$((at + 1)) of ${#hits[@]}$uN"; fi
    if ((${#more[@]})); then
      ui_line ""
      for i in "${more[@]:0:$((ui_rows - ui_used > 4 ? ui_rows - ui_used - 4 : 0))}"; do ui_line "   $uDim${i:0:ui_wide-3}$uN"; done
    fi
    ui_show "↑ ↓ move   Enter choose   Esc back${4:+   type to search}"
    ui_key
    case "$key" in
      up) if ((at > 0)); then at=$((at - 1)); elif ((${#hits[@]})); then at=$((${#hits[@]} - 1)); fi ;;
      down) if ((at < ${#hits[@]} - 1)); then at=$((at + 1)); else at=0; fi ;;
      pgup) at=$((at > room ? at - room : 0)) ;;
      pgdn) if ((${#hits[@]})); then at=$((at + room < ${#hits[@]} ? at + room : ${#hits[@]} - 1)); fi ;;
      enter) if ((${#hits[@]})); then printf -v "$1" %s "${ui_value[hits[at]]}"; go=next; break; fi ;;
      esc) go=back; break ;;
      end) die "The keyboard is gone, so nothing was changed." ;;
      back) if [ "$look" ]; then look="${look%?}"; fresh=yes; fi ;;
      wipe) look=""; fresh=yes ;;
      ?) if [ "${4:-}" ]; then look+="$key"; fresh=yes; fi ;;
    esac
  done
  ui_error="" ui_about=""
}

# ui_checks "Title" "Explanation": the values are names of variables that hold yes or no.
ui_checks() {
  local key at=0 i box text
  while :; do
    ui_begin "$1" "$2"
    for i in "${!ui_value[@]}"; do
      box="[ ]"; if [ "${!ui_value[i]}" = yes ]; then box="[■]"; fi
      printf -v text '%-*s' $((ui_wide - 6)) "${ui_label[i]:0:ui_wide-6}"
      if ((i == at)); then ui_line "$uSel $box $text $uN"; else ui_line " $box $text"; fi
    done
    ui_show "↑ ↓ move   Space on or off   Enter continue   Esc back"
    ui_key
    case "$key" in
      up | down) at=$(((at + (${#key} == 2 ? -1 : 1) + ${#ui_value[@]}) % ${#ui_value[@]})) ;;
      ' ') if [ "${!ui_value[at]}" = yes ]; then printf -v "${ui_value[at]}" no; else printf -v "${ui_value[at]}" yes; fi ;;
      enter) go=next; break ;;
      esc) go=back; break ;;
      end) die "The keyboard is gone, so nothing was changed." ;;
    esac
  done
}

# ui_input VAR "Title" "Explanation" [hide]: a line of text. Starts with what VAR holds, unless it is hidden.
ui_input() {
  local key ui_typed="" seen
  if [ -z "${4:-}" ]; then ui_typed="${!1}"; fi
  while :; do
    ui_begin "$2" "$3"
    seen="$ui_typed"; if [ "${4:-}" ]; then seen="${ui_typed//?/•}"; fi
    if ((${#seen} > ui_wide - 4)); then seen="${seen: -$((ui_wide - 4))}"; fi
    ui_line "$uAcc>$uN $seen$uAcc█$uN"
    ui_show "Enter continue   Esc back"
    ui_key
    case "$key" in
      enter) printf -v "$1" %s "$ui_typed"; go=next; break ;;
      esc) go=back; break ;;
      end) die "The keyboard is gone, so nothing was changed." ;;
      back) ui_typed="${ui_typed%?}" ;;
      wipe) ui_typed="" ;;
      ?) ui_typed+="$key" ;;
    esac
  done
  ui_error=""
}
# ui_secret VAR "Title" "Explanation": asks twice
ui_secret() {
  local ui_one="" ui_two=""
  while :; do
    ui_input ui_one "$2" "$3" hide
    if [ "$go" = back ]; then return 0; fi
    if [ -z "$ui_one" ]; then ui_error="It can't be empty."; continue; fi
    ui_input ui_two "$2" "Type it once more." hide
    if [ "$go" = back ]; then continue; fi
    if [ "$ui_one" = "$ui_two" ]; then printf -v "$1" %s "$ui_one"; return 0; fi
    ui_error="Those two weren't the same."
  done
}

# ---------- the progress screen ----------
# ui_work "Title" LOG STEP...: draws in the background until ui_rest. ui_next goes on to the next step.
ui_painter="" ui_state=""
ui_clock() { printf '%*s' "${2:-0}" "$(($1 / 60)):$(($1 % 60 / 10))$(($1 % 10))"; }
ui_work() {
  local title="$1" log="$2"; shift 2
  local steps=("$@")
  ui_state="$(mktemp)" ui_of=0
  (
    set +eE; trap - ERR EXIT TERM; trap '' INT
    began=$SECONDS turn=0 spin=('|' '/' '-' "\\")
    while :; do
      mapfile -t past < "$ui_state"   # when each step began
      now=$((${#past[@]}))
      ui_begin "$title" ""
      for i in "${!steps[@]}"; do
        printf -v text '%-*s' $((ui_wide - 9)) "${steps[i]}"
        if ((i < now - 1)); then ui_line " $uOk√$uN $text $uDim$(ui_clock $((past[i + 1] - past[i])) 5)$uN"
        elif ((i == now - 1)); then ui_line " $uAcc${spin[turn % 4]}$uN $uB$text$uN $uDim$(ui_clock $((SECONDS - past[i])) 5)$uN"
        else ui_line "   $uDim$text$uN"; fi
      done
      ui_line ""
      ui_bar $((now > 0 ? now - 1 : 0)) ${#steps[@]} "$(ui_clock $((SECONDS - began)))"
      ui_line ""
      room=$((ui_rows - ui_used - 3)); if ((room > 12)); then room=12; fi
      if ((room > 0)); then
        while IFS= read -r text; do
          text="${text%$'\r'}"; text="${text##*$'\r'}"; text="${text//$'\t'/ }"
          ui_line "$uDim${text:0:ui_wide}$uN"
        done < <(tail -c 8000 "$log" | sed -E 's/\x1b\[[0-9;?]*[A-Za-z]//g; s/\x1b//g' | grep -a '[^[:space:]]' | tail -n "$room")
      fi
      ui_show "The whole log is in $log"
      turn=$((turn + 1))
      sleep 0.25
    done
  ) >/dev/null 2>&1 &
  ui_painter=$!
}
ui_next() { echo "$SECONDS" >> "$ui_state"; }
ui_rest() {
  if [ -z "$ui_painter" ]; then return 0; fi
  kill "$ui_painter" 2>/dev/null || true
  wait "$ui_painter" 2>/dev/null || true
  ui_painter=""
  rm -f "$ui_state"
}
