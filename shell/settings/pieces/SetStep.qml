import QtQuick
// A row for small whole numbers.
SetRow {
  id: root
  property alias value: spin.value
  property alias from: spin.from
  property alias to: spin.to
  property alias step: spin.step
  property alias unit: spin.unit
  signal moved(real value)
  Undo { row: root }
  SetSpin { id: spin; name: root.title; onMoved: (v) => root.moved(v) }
}
