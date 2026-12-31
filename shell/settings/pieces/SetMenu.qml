import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Effects
import qs.core
import qs.ui
// The menu of a select row. options: [[value, label, icon?, pointer file?], ...]. Long lists get a search field.
Popup {
  id: root
  property var options: []
  property var value
  property bool fontPreview: false
  readonly property bool long_: options.length > 9
  property bool up: false
  signal picked(var value)
  function toggle() { opened ? close() : open() }
  function take(o) { if (!o) return; close(); picked(o[0]) }
  focus: true; padding: 4; margins: 12
  closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutsideParent
  width: Math.max(200, Math.min(320, long_ ? 300 : wide.width + 56 + (options.some((o) => o[2]) ? 28 : 0)))
  x: (parent?.width ?? 0) - width; y: up ? -height - 8 : (parent?.height ?? 0) + 8
  TextMetrics { id: wide; font.family: Theme.font; font.pixelSize: Math.round(12 * Theme.size / 11.25); text: root.options.reduce((a, o) => String(o[1]).length > a.length ? String(o[1]) : a, "") }
  onAboutToShow: { q.clear(); const w = parent.Window.window; const at = parent.mapToItem(null, 0, parent.height).y; up = !!w && at + height + 20 > w.height && at - parent.height > height + 20 }
  onOpened: { list.currentIndex = options.findIndex((o) => o[0] === value); list.positionViewAtIndex(Math.max(0, list.currentIndex), ListView.Center); if (long_) q.input.forceActiveFocus(); else list.forceActiveFocus() }
  enter: Transition { Ease { property: "opacity"; from: 0; to: 1 } }
  exit: Transition { Ease { property: "opacity"; to: 0 } }
  background: Item {
    transform: Scale { yScale: grow.v; origin.y: root.up ? root.height : 0 }
    RectangularShadow { anchors.fill: parent; radius: 16; blur: 12; offset.y: 3; color: Theme.tint(Qt.color("black"), 0.3) }
    Rectangle { anchors.fill: parent; radius: Math.min(16, Theme.radius); color: Theme.low }
  }
  QtObject { id: grow; property real v: root.visible ? 1 : 0.1; Behavior on v { Move { base: 440 } } }
  contentItem: Column {
    spacing: 4
    SetInput {
      id: q
      visible: root.long_; width: parent.width; icon: "search"; hint: "Search"
      input.Keys.onDownPressed: list.incrementCurrentIndex()
      input.Keys.onUpPressed: list.decrementCurrentIndex()
      onReturned: root.take(list.model[Math.max(0, list.currentIndex)])
    }
    ListView {
      id: list
      width: parent.width; height: Math.min(contentHeight, 344); clip: true; boundsBehavior: Flickable.StopAtBounds
      model: { if (!root.visible) return []; const t = q.input.text.trim().toLowerCase(); const w = t.split(/\s+/); return t && root.long_ ? root.options.filter((o) => { const n = String(o[1]).toLowerCase(); return w.every((x) => n.includes(x)) }) : root.options }
      onModelChanged: if (root.opened) currentIndex = 0
      Accessible.role: Accessible.List
      Keys.onReturnPressed: root.take(model[currentIndex])
      Keys.onEnterPressed: root.take(model[currentIndex])
      Keys.onSpacePressed: root.take(model[currentIndex])
      delegate: Rectangle {
        id: opt
        required property var modelData
        required property int index
        readonly property bool here: modelData[0] === root.value
        readonly property bool aim: ListView.isCurrentItem && !here
        readonly property color ink: here ? Theme.thirdInk : Theme.fg
        width: list.width; implicitHeight: Math.max(40, name.implicitHeight + 24)
        color: here ? Theme.thirdC : aim ? Theme.tint(Theme.fg, 0.08) : "transparent"
        topLeftRadius: index === 0 || here ? 12 : 4; topRightRadius: topLeftRadius
        bottomLeftRadius: index === list.count - 1 || here ? 12 : 4; bottomRightRadius: bottomLeftRadius
        Accessible.role: Accessible.ListItem; Accessible.name: modelData[1]; Accessible.selected: here
        SetWave { area: om; ink: opt.ink }
        Icon { id: sym; visible: !!opt.modelData[2]; name: opt.modelData[2] ?? ""; size: 20; x: 12; anchors.verticalCenter: parent.verticalCenter; color: opt.here ? opt.ink : Theme.dim }
        Loader { id: pic; active: !!opt.modelData[3]; x: 12; anchors.verticalCenter: parent.verticalCenter; sourceComponent: CursorPic { path: opt.modelData[3]; size: 24; color: opt.ink } }
        Say { id: name; anchors { left: parent.left; right: parent.right; leftMargin: pic.active ? 48 : sym.visible ? 40 : 12; rightMargin: 12; verticalCenter: parent.verticalCenter } text: opt.modelData[1]; family: root.fontPreview && opt.modelData[0] ? opt.modelData[0] : Theme.font; color: opt.ink }
        MouseArea { id: om; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.take(opt.modelData) }
      }
    }
  }
}
