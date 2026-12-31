import QtQuick
import qs.settings.pieces
import qs.ui
// One Wallhaven filter field: Field in the frame panel, SetInput in Settings.
Item {
  id: root
  property bool settings: false
  property string icon
  property string hint
  property bool secret: false
  readonly property string text: root.settings ? si.input.text : fi.text
  readonly property bool inputActiveFocus: root.settings ? si.input.activeFocus : fi.input.activeFocus
  signal edited(string text)
  signal accepted(string text)
  signal returned()
  function setText(t) { if (root.settings) si.input.text = String(t ?? ""); else fi.text = String(t ?? "") }
  implicitWidth: root.settings ? 250 : 260
  implicitHeight: root.settings ? 36 : 34
  Field {
    id: fi
    anchors.fill: parent
    visible: !root.settings
    enabled: visible
    icon: root.icon; hint: root.hint; secret: root.secret
    onEdited: (t) => root.edited(t)
    onAccepted: (t) => root.accepted(t)
  }
  SetInput {
    id: si
    anchors.fill: parent
    visible: root.settings
    enabled: visible
    icon: root.icon; hint: root.hint; secret: root.secret
    onAccepted: (t) => root.accepted(t)
    onReturned: root.returned()
  }
}
