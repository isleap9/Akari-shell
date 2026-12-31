import QtQuick
import qs.core
import qs.ui
// A split button that opens a menu of choices.
Split {
  id: root
  property var options: []
  property var value
  property bool fontPreview: false
  property string name
  property string empty: "Choose…"
  signal picked(var value)
  readonly property var match: options.find((o) => o[0] === value)
  own: false; tonal: true; most: 240
  icon: match?.[2] ?? ""; text: match ? match[1] : value ? String(value) : empty
  family: fontPreview && value ? value : Theme.font
  activeFocusOnTab: enabled
  Accessible.role: Accessible.ComboBox; Accessible.name: (name ? name + ", " : "") + text; Accessible.onPressAction: open = true
  Keys.onReturnPressed: open = !open
  Keys.onEnterPressed: open = !open
  Keys.onSpacePressed: open = !open
  Keys.onDownPressed: open = true
  onClicked: open = !open
  onOpenChanged: open ? menu.open() : menu.close()
  SetMenu { id: menu; options: root.options; value: root.value; fontPreview: root.fontPreview; onPicked: (v) => root.picked(v); onClosed: { root.open = false; root.forceActiveFocus(); root.quiet = true } }
  property bool quiet: false
  onActiveFocusChanged: if (!activeFocus) quiet = false
  Rectangle { visible: root.activeFocus && !root.quiet && !root.open; anchors { fill: parent; margins: -4 } radius: 22; color: "transparent"; border.width: 2; border.color: Theme.accent }
}
