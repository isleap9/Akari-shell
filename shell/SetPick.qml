import QtQuick
// A row with a menu of choices.
SetRow {
  id: root
  property alias options: ch.options
  property alias value: ch.value
  property alias empty: ch.empty
  property alias fontPreview: ch.fontPreview
  signal picked(var value)
  Undo { row: root }
  SetChoice { id: ch; name: root.title; most: Math.min(240, root.width / 2 - 20); onPicked: (v) => root.picked(v) }
}
