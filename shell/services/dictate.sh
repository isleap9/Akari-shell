#!/usr/bin/env bash
# The work behind Dictate.qml. Nothing here goes online except `get`, which fetches the model once.
#   state               says which parts are there: "programs" and "model", one on each line
#   get                 downloads the model and tells how far it is: "at <bytes> <all>", then "done"
#   paste <text> <command>   copies the text, runs the command that pastes it, and puts back what was copied before
#   warm <port> <key>   lets the graphics driver prepare itself, which takes seconds the very first time
#   drop                removes the model
#   serve <port> <key>  keeps the model in memory and answers on this PC only, under an address nobody can guess
#   record <file>       records the microphone until it is told to stop
#   write <file> <port> <key> <language>   prints what was said, and removes the recording
set -u
dir="${XDG_DATA_HOME:-$HOME/.local/share}/akari/dictation"
model="$dir/ggml-large-v3-turbo-q5_0.bin"; vad="$dir/ggml-silero-v5.1.2.bin"
hub=https://huggingface.co
# file, bytes, checksum, address. A fixed version, so what arrives is always what was tested.
parts=(
  "$vad 885098 29940d98d42b91fbd05ce489f3ecf7c72f0a42f027e4875919a28fb4c04ea2cf $hub/ggml-org/whisper-vad/resolve/9ffd54a1e1ee413ddf265af9913beaf518d1639b/ggml-silero-v5.1.2.bin"
  "$model 574041195 394221709cd5ad1f40c46e6031ca61bce88931e6e088c188294c6d5a55ffa7e2 $hub/ggerganov/whisper.cpp/resolve/5359861c739e955e79d9a303bcbc70fb988958b1/ggml-large-v3-turbo-q5_0.bin"
)
size() { stat -c %s -- "$1" 2>/dev/null || echo 0; }
# ask <file> <port> <key> <language>. The model may still be loading.
ask() {
  for ((i = 0; i < 150; i++)); do
    if (exec 3<>"/dev/tcp/127.0.0.1/$2") 2>/dev/null; then break; fi
    sleep 0.1
  done
  curl -fsS --noproxy '*' --max-time 180 -F "file=@\"$1\"" -F response_format=json -F "language=$4" "http://127.0.0.1:$2/$3"
}
# Ends with whoever started it, also when that crashes. KILL, because Quickshell starts everything with TERM blocked.
bound() { exec setpriv --pdeathsig KILL -- "$@"; }

case "${1:-}" in
  state)
    if command -v whisper-server >/dev/null && command -v wtype >/dev/null; then echo programs; fi
    if [[ -s $model && -s $vad ]]; then echo model; fi
    ;;
  get)
    mkdir -p -- "$dir" || exit 1
    pid=
    trap '[[ -n $pid ]] && kill -KILL "$pid" 2>/dev/null; exit 1' INT
    for p in "${parts[@]}"; do
      read -r file bytes sum url <<<"$p"
      if [[ -s $file ]]; then continue; fi
      if (($(size "$file.part") < bytes)); then
        # Goes on where an earlier try stopped.
        (bound curl -fsSL -C - --retry 3 --connect-timeout 20 --speed-limit 1000 --speed-time 30 -o "$file.part" "$url") & pid=$!
        while kill -0 "$pid" 2>/dev/null; do echo "at $(size "$file.part") $bytes"; sleep 0.4; done
        wait "$pid" || { echo "Couldn't download it. What has arrived is kept" >&2; exit 1; }
        pid=
      fi
      echo checking
      if ! echo "$sum  $file.part" | sha256sum -c --status; then rm -f -- "$file.part"; echo "The download was damaged. Try it again" >&2; exit 1; fi
      mv -- "$file.part" "$file"
    done
    echo done
    ;;
  paste)
    umask 077; d="$(mktemp -d)" || exit 1
    trap 'rm -rf -- "$d"' EXIT
    had="$(wl-paste --list-types 2>/dev/null)"; kind=
    for t in text/uri-list image/png text/plain "$(grep -m1 / <<<"$had")"; do if [[ -n $t ]] && grep -qxF -- "$t" <<<"$had"; then kind=$t; wl-paste -n -t "$t" >"$d/had" 2>/dev/null; break; fi; done
    # A password stays out of the history when it comes back, too.
    secret=(); if grep -qxF x-kde-passwordManagerHint <<<"$had"; then secret=(--sensitive); fi
    # Marked as a secret, so the clipboard history leaves it out.
    printf %s "$2" | wl-copy --sensitive -t text/plain || exit 1
    sleep 0.15; sh -c "$3" >/dev/null; code=$?
    sleep 0.5
    if [[ -n $kind ]]; then wl-copy "${secret[@]}" -t "$kind" <"$d/had"; else wl-copy --clear; fi
    exit "$code"
    ;;
  drop) rm -f -- "$model" "$vad" "$model.part" "$vad.part"; rmdir -- "$dir" 2>/dev/null ;;
  serve) bound whisper-server -m "$model" --host 127.0.0.1 --port "$2" --inference-path "/$3" -nt -sns ;;
  record)
    umask 077; mkdir -p -- "$(dirname -- "$2")"
    bound pw-record --rate 16000 --channels 1 --format s16 -P '{ "application.name": "Akari", "media.name": "Dictation" }' "$2"
    ;;
  write)
    d="$2.d"; mkdir -m 700 -- "$d" || exit 1
    trap 'rm -rf -- "$2" "$d"' EXIT
    # A quiet microphone is made louder first, or nothing in it counts as speech.
    top="$(ffmpeg -hide_banner -nostdin -i "$2" -af volumedetect -f null - 2>&1 | sed -n 's/.*max_volume: \(-\?[0-9]*\).*/\1/p')"
    gain=$((-3 - ${top:--91})); if ((gain > 30)); then gain=30; elif ((gain < 0)); then gain=0; fi
    ffmpeg -v error -nostdin -i "$2" -af "volume=${gain}dB" "$d/loud.wav" || exit 1
    # Whisper makes something up when nobody speaks, so silence never gets there. Only long silence around the words goes: cut
    # any closer, and it takes the first word along.
    read -r from to < <(whisper-vad-speech-segments -np -vt 0.4 -vm "$vad" -f "$d/loud.wav" 2>/dev/null |
      LC_ALL=C awk '/^Speech segment/ { gsub(",", ""); if (!n++) a = $6 / 100 - 1; b = $9 / 100 + 0.6 } END { if (n) printf "%.2f %.2f\n", (a > 0 ? a : 0), b }')
    if [[ -z ${from:-} ]]; then exit 0; fi
    ffmpeg -v error -nostdin -ss "$from" -to "$to" -i "$d/loud.wav" -c:a pcm_s16le "$d/say.wav" || exit 1
    ask "$d/say.wav" "$3" "$4" "$5" | jq -r '.text // ""'
    exit "${PIPESTATUS[0]}"
    ;;
  warm)
    d="$(mktemp -d)" || exit 1
    trap 'rm -rf -- "$d"' EXIT
    ffmpeg -v error -nostdin -f lavfi -i anullsrc=r=16000:cl=mono -t 1 "$d/warm.wav" && ask "$d/warm.wav" "$2" "$3" auto >/dev/null
    ;;
  *) exit 2 ;;
esac
