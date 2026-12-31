import QtQuick
import qs.core
// "Back to default", shown on a settings row whose `key` was changed.
SetTap {
  id: root
  required property Item row
  readonly property bool moved: row.key.includes(".") && JSON.stringify(Cfg.get(row.key)) !== JSON.stringify(Cfg.initial(row.key))
  visible: moved && Cfg.initial(row.key) !== undefined
  icon: "undo"; label: "Back to default"; tone: "text"; size: 20; pad: 5
  onClicked: Cfg.set(row.key, Cfg.initial(row.key))
}
