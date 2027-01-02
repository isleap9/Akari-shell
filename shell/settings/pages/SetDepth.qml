import QtQuick
import QtQuick.Layouts
import qs.core
import qs.services
import qs.settings.pieces
// Settings > Desktop widgets > Behind the picture: what its switch still needs.
ColumnLayout {
  id: root
  spacing: 2
  readonly property bool on: Cfg.o.desk.behind
  readonly property var cut: Depth.cuts[Walls.path]
  Component.onCompleted: if (on) Depth.look()
  SetRow {
    visible: root.on && Depth.known && !Depth.programs
    first: true; last: Depth.model; icon: "extension"; title: "Get the programs"; hint: "'Clock behind the picture' in Akari Hello"
    SetTap { text: "Open Akari Hello"; onClicked: Sys.sh("qs -c akari ipc call shell hello get") }
  }
  SetRow {
    visible: root.on && Depth.known && !Depth.model; first: Depth.programs; last: true
    icon: "download"; bad: !!Depth.trouble && !Depth.getting
    title: Depth.checking ? "Checking the download…" : Depth.getting ? "Downloading…  " + Math.round(Depth.got * 100) + "%" : "Download the model that finds them"
    hint: !Depth.getting && Depth.trouble || "180 MB, once. Your pictures stay on this PC"
    SetTap { tone: Depth.getting ? "tonal" : "filled"; text: Depth.getting ? "Stop" : "Download"; onClicked: Depth.getting ? Depth.unfetch() : Depth.fetch() }
  }
  SetRow {
    visible: root.on && Depth.ready
    first: true; icon: "person"; bad: !!Depth.trouble
    title: "This wallpaper"
    hint: Depth.trouble || (Walls.isVideo(Walls.path) ? "Videos can't have the clock behind them" : Cfg.o.wall.fit !== "crop" ? "Only works when the wallpaper fills the screen" : Depth.busy ? "Looking at the picture…" : root.cut ? "Ready. The clock goes behind when it stays readable" : "Nothing on it stands out, so the clock stays in front")
  }
  SetRow {
    visible: root.on && Depth.ready; last: true; icon: "delete"; title: "Remove the model"; hint: "Frees 180 MB on your disk"
    SetTap { tone: "text"; ink: Theme.bad; text: "Remove"; onClicked: Depth.drop() }
  }
}
