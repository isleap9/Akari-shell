import QtQuick
import qs.core
import qs.ui

// How many of something a bar widget has, on a small plate of its own.
Rectangle {
  id: root
  property int n: 0
  property int cell: 40                    // the height of the widget it is in
  property bool on: false                  // the widget's pill is filled, because its panel is open
  property bool vivid: false
  readonly property bool lively: vivid && !on
  implicitHeight: Math.round(cell * 0.55); implicitWidth: Math.max(implicitHeight, label.implicitWidth + 12); radius: height / 2
  color: on ? Theme.ink : lively ? Theme.accent : Theme.secondC
  Txt { id: label; anchors.centerIn: parent; text: root.n; step: -2; weight: Font.Bold; color: root.on ? Theme.accent : root.lively ? Theme.ink : Theme.secondInk }
}
