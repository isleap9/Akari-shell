#!/usr/bin/env bash
# The work behind Depth.qml. Nothing here goes online except `get`, which fetches the model once.
#   state          says which parts are there: "programs" and "model", one on each line
#   get            downloads the model and tells how far it is: "at <bytes> <all>", then "done"
#   cut <picture>  prints where the cut-out is and a rough map of it, or null when nothing on the picture stands out
#   drop           removes the model and every cut-out
set -u
dir="${XDG_DATA_HOME:-$HOME/.local/share}/akari/depth"; cache="${XDG_CACHE_HOME:-$HOME/.cache}/akari/depth"
here="$(dirname -- "$(readlink -f -- "$0")")"
hub=https://github.com/danielgatis/rembg/releases/download/v0.0.0
# DIS (IS-Net), made for cutting out whatever a picture is about. It does drawings as well as photos.
name=isnet-general-use bytes=178648008 sum=60920e99c45464f2ba57bee2ad08c919a52bbf852739e96947fbb4358c0d964a
model="$dir/$name.onnx"
# Arch's own Python, where pacman puts the packages, and not one from a virtual environment.
py=/usr/bin/python3
size() { stat -c %s -- "$1" 2>/dev/null || echo 0; }
# Ends with whoever started it. KILL, because Quickshell starts everything with TERM blocked.
bound() { exec setpriv --pdeathsig KILL -- "$@"; }

case "${1:-}" in
  state)
    if "$py" -c 'import sys, importlib.util as u; sys.exit(not all(map(u.find_spec, ("onnxruntime", "numpy", "PIL"))))' 2>/dev/null; then echo programs; fi
    if [[ -s $model ]]; then echo model; fi
    ;;
  get)
    mkdir -p -- "$dir" || exit 1
    pid=
    trap '[[ -n $pid ]] && kill -KILL "$pid" 2>/dev/null; exit 1' INT
    if [[ ! -s $model ]]; then
      if (($(size "$model.part") < bytes)); then
        # Goes on where an earlier try stopped.
        (bound curl -fsSL -C - --retry 3 --connect-timeout 20 --speed-limit 1000 --speed-time 30 -o "$model.part" "$hub/$name.onnx") & pid=$!
        while kill -0 "$pid" 2>/dev/null; do echo "at $(size "$model.part") $bytes"; sleep 0.4; done
        wait "$pid" || { echo "Couldn't download it. What has arrived is kept" >&2; exit 1; }
        pid=
      fi
      echo checking
      if ! echo "$sum  $model.part" | sha256sum -c --status; then rm -f -- "$model.part"; echo "The download was damaged. Try it again" >&2; exit 1; fi
      mv -- "$model.part" "$model"
    fi
    echo done
    ;;
  cut)
    mkdir -p -- "$cache" || exit 1
    # A picture that has changed under the same name is a new one.
    key="$(printf '%s\n' "$2" "$(stat -Lc '%Y %s' -- "$2")" "$name" 2 | md5sum | cut -c1-32)"; out="$cache/$key"
    # One at a time: each takes over a gigabyte of memory for a moment.
    if [[ ! -s $out.json ]]; then
      exec 9>"$cache/lock"; flock 9
      if [[ ! -s $out.json ]]; then nice -n 19 setpriv --pdeathsig KILL -- "$py" -I "$here/depth.py" "$model" "$2" "$out" || exit 1; fi
    fi
    cat -- "$out.json"
    ;;
  drop) rm -rf -- "$dir" "$cache" ;;
  *) exit 2 ;;
esac
