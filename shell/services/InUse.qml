pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import qs.core

// Which apps listen to a microphone or look through a camera right now. Only looked at while something shows it (`users`).
// PipeWire says what is connected to what, so an app that records the PC's own sound (cava, a screen recorder) doesn't count.
// Many apps open a camera without PipeWire. Those are found by who has its file open, and only on a PC with a camera.
Singleton {
  id: root
  property int users: 0
  readonly property var links: users > 0 ? Pipewire.linkGroups.values.filter((g) => g?.source && g.target && !g.source.isStream && (g.target.type === PwNodeType.AudioInStream && g.source.type !== PwNodeType.AudioSink || eyes.includes(g.source))) : []
  // A shared screen is a video source as well, so a camera has to say that it is one.
  readonly property var videos: users > 0 ? Pipewire.nodes.values.filter((n) => n?.type === PwNodeType.VideoSource) : []
  readonly property var eyes: videos.filter((n) => n.properties?.["media.role"] === "Camera" || /^(v4l2|libcamera)_input/.test(n.name))
  PwObjectTracker { objects: root.videos }
  PwObjectTracker { objects: root.links.concat(root.links.map((g) => g.target), root.links.map((g) => g.source)) }
  readonly property var live: links.filter((g) => g.state === PwLinkState.Active)
  readonly property var mics: names(live.filter((g) => ear(g.source)).map((g) => called(g.target)))
  readonly property var cams: names(live.filter((g) => eyes.includes(g.source)).map((g) => called(g.target)).concat(openers))
  readonly property bool mic: mics.length > 0
  readonly property bool cam: cams.length > 0
  // One line per app: [{ name, mic, cam }]
  readonly property var apps: names(mics.concat(cams)).map((n) => ({ name: n, mic: mics.includes(n), cam: cams.includes(n) }))

  // Quickshell has no type for a virtual microphone, such as one that takes the noise out.
  function ear(n) { return n.type === PwNodeType.AudioSource || n.type === PwNodeType.AudioDuplex || n.properties?.["media.class"] === "Audio/Source/Virtual" }
  function names(list) { return list.filter((n, i) => n && list.indexOf(n) === i).sort() }
  function called(node) { const p = node.properties ?? {}; return nice(p["application.name"] || p["application.process.binary"] || node.description || node.name) }
  function nice(s) { s = String(s ?? "").replace(/ input$/, ""); return s === "quickshell" || s === "qs" ? "Akari" : Sys.entryFor(s)?.name ?? s }

  readonly property bool hasCam: eyes.length > 0
  onHasCamChanged: if (!hasCam) openers = []
  property var openers: []
  Timer { interval: 5000; repeat: true; triggeredOnStart: true; running: root.hasCam && !Sys.locked; onTriggered: if (!look.running) look.running = true }
  Process {
    id: look
    command: ["sh", "-c", "find /proc/[0-9]*/fd -lname '/dev/video*' 2>/dev/null | cut -d/ -f3 | sort -u | while read -r p; do cat /proc/$p/comm; done 2>/dev/null"]
    stdout: StdioCollector { onStreamFinished: { const n = text.trim().split("\n").filter((x) => x && !/^(pipewire|wireplumber)/.test(x)).map(root.nice); if (root.hasCam && JSON.stringify(n) !== JSON.stringify(root.openers)) root.openers = n } }
  }
}
