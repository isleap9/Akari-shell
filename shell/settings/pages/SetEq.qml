import QtQuick
import QtQuick.Layouts
import qs.core
import qs.services
import qs.settings.pieces
import qs.ui
// Settings > Sound: the ten-band equaliser.
ColumnLayout {
  id: root
  spacing: 2
  Component.onCompleted: Eq.look()
  SetRow {
    visible: !Eq.ready
    first: true; last: true; icon: "equalizer"; title: "Equaliser"; hint: "Needs EasyEffects and its LSP plugins. Get 'Sound' in Akari Hello"
    SetTap { text: "Open Akari Hello"; onClicked: Sys.sh("qs -c akari ipc call shell hello get") }
  }
  SetFlip { visible: Eq.ready; first: true; last: !Cfg.o.eq.on; icon: "equalizer"; title: "Equaliser"; hint: "Uses EasyEffects"; on: Cfg.o.eq.on; onToggled: Cfg.toggle("eq.on") }
  SetBox {
    visible: Eq.ready && Cfg.o.eq.on; last: true; label: "Equaliser bands"
    implicitHeight: sets.height + 236
    Flow {
      id: sets
      x: 20; y: 16; width: parent.width - 40; spacing: 6
      Repeater { model: Eq.sets; SetTap { required property var modelData; tone: "filled"; toggle: true; on: JSON.stringify(Eq.bands) === JSON.stringify(modelData[1]); text: modelData[0]; onClicked: Cfg.set("eq.bands", modelData[1]) } }
    }
    Row {
      id: bars
      anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 16 }
      Repeater {
        model: 10
        Column {
          id: bd
          required property int index
          readonly property int v: Eq.bands[index]
          readonly property string hz: Eq.hz[index] >= 1000 ? Eq.hz[index] / 1000 + "k" : Eq.hz[index]
          function put(v) { v = Math.max(-12, Math.min(12, Math.round(v))); if (v !== bd.v) Eq.band(index, v) }
          width: bars.width / 10; spacing: 4
          Say { anchors.horizontalCenter: parent.horizontalCenter; text: (bd.v > 0 ? "+" : "") + bd.v; pt: 11; color: Theme.line }
          Item {
            id: hold
            width: parent.width; height: 140
            activeFocusOnTab: true
            Accessible.role: Accessible.Slider; Accessible.name: bd.hz + " hertz, " + bd.v; Accessible.onIncreaseAction: bd.put(bd.v + 1); Accessible.onDecreaseAction: bd.put(bd.v - 1)
            Keys.onUpPressed: bd.put(bd.v + 1)
            Keys.onDownPressed: bd.put(bd.v - 1)
            Rectangle { anchors { fill: parent; margins: -3 } radius: 10; color: "transparent"; visible: hold.activeFocus; border.width: 2; border.color: Theme.accent }
            Swell { anchors.centerIn: parent; width: 140; rotation: -90; h: 12; label: bd.hz + " hertz"; value: (bd.v + 12) / 24; onMoved: (v) => bd.put(v * 24 - 12) }
          }
          Say { anchors.horizontalCenter: parent.horizontalCenter; text: bd.hz; pt: 11; color: Theme.dim }
        }
      }
    }
  }
}
