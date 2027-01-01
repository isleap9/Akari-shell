#!/usr/bin/env bash
# Several outputs as one (Together.qml). A small PipeWire process of its own holds the joint output, so sound goes on while
# the shell restarts. An output that is unplugged leaves it, and joins again when it comes back.
#   together.sh on <node> <volume> <muted 0|1> <output>...   joins these outputs in <node>, and ends any earlier joint output
#   together.sh off [output]                                 ends it, and plays through <output> again
set -uo pipefail
dir=${XDG_RUNTIME_DIR:?}/akari-together
mkdir -p "$dir"
exec 9>"$dir/.lock"; flock 9

id() { pw-dump 2>/dev/null | jq -r --arg n "$1" 'first(.[] | select(.type == "PipeWire:Interface:Node" and .info.props["node.name"] == $n) | .id) // empty'; }
# WirePlumber remembers this one, also while it is away.
play() { pw-metadata 0 default.configured.audio.sink "$(jq -cn --arg n "$1" '{name: $n}')" Spa:String:JSON >/dev/null; }
# Ends the joint outputs, except <node>.
end() {
  local f
  for f in "$dir"/*.conf; do
    [[ -e $f && $f != "$dir/$1.conf" ]] || continue
    pkill -xf "pipewire -c $f"
    rm -f -- "$f"
  done
}

case ${1:-} in
  on)
    node=$2 volume=$3 muted=$4; shift 4
    [[ $node =~ ^akari-together-[a-z0-9]+$ && $# -gt 0 ]] || exit 2
    conf=$dir/$node.conf
    if [[ -z $(id "$node") ]]; then
      pkill -xf "pipewire -c $conf"
      # shellcheck disable=SC2016
      jq -n --arg node "$node" '{
        "context.properties": {"log.level": 2, "core.daemon": false},
        "context.spa-libs": {"audio.convert.*": "audioconvert/libspa-audioconvert", "support.*": "support/libspa-support"},
        "context.modules": [
          {name: "libpipewire-module-rt", args: {}, flags: ["ifexists", "nofail"]},
          {name: "libpipewire-module-protocol-native"}, {name: "libpipewire-module-client-node"}, {name: "libpipewire-module-adapter"},
          {name: "libpipewire-module-combine-stream", args: {
            "combine.mode": "sink", "node.name": $node, "node.description": "Several outputs", "combine.latency-compensate": true,
            "combine.props": {"audio.position": ["FL", "FR"]},
            "stream.props": {"media.class": "Stream/Output/Audio/Internal", "node.dont-fallback": true, "state.restore-props": false, "state.restore-target": false},
            "stream.rules": [{matches: ($ARGS.positional | map({"media.class": "Audio/Sink", "node.name": .})), actions: {"create-stream": {}}}]}}]
      }' --args "$@" > "$conf" || exit 1
      setsid pipewire -c "$conf" </dev/null >/dev/null 2>&1 9>&- &
      for _ in {1..50}; do n=$(id "$node"); [[ -n $n ]] && break; sleep 0.1; done
      [[ -n ${n:-} ]] || { pkill -xf "pipewire -c $conf"; rm -f -- "$conf"; exit 1; }
      # Before anything plays through it, or it would start at full volume.
      wpctl set-volume "$n" "$volume"; wpctl set-mute "$n" "$muted"
    fi
    play "$node"
    sleep 0.3      # let what is playing move over
    end "$node" ;;
  off)
    if [[ -n ${2:-} ]]; then play "$2"; sleep 0.3; fi
    end "" ;;
  *) echo "usage: together.sh on <node> <volume> <muted> <output>... | off [output]" >&2; exit 2 ;;
esac
