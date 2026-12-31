import QtQuick
import QtQuick.Layouts
import qs.core
import qs.settings.pieces
import qs.ui
import "../core/Places.js" as Places
// One page: its title, a back button when it is a sub-page, and its content in the middle.
FocusScope {
  id: root
  property string pid
  readonly property var p: Places.page(pid)
  property string title: p?.n ?? ""
  property bool sub: !!p?.up
  default property alias body: col.data
  signal go(string id, string at)
  signal back()
  function find(item, key) {
    for (const c of item.children) { if (c.key === key && c.visible) return c; const f = find(c, key); if (f) return f }
    return null
  }
  // Scrolls to a row and lights it up. A row that is hidden for now gives way to the switch that shows it.
  function seek(key) {
    const it = find(col, key); if (!it) return false
    flick.reveal(it, true)
    const box = it.item?.flash ? it.item : it
    if (box.flash) box.flash()
    return true
  }
  Item {
    id: top
    z: 1; width: parent.width; height: Math.max(name.implicitHeight, root.sub ? 40 : 0)
    MouseArea { anchors.fill: parent; onClicked: root.forceActiveFocus() }
    RowLayout {
      anchors { left: parent.left; right: parent.right; rightMargin: 24; verticalCenter: parent.verticalCenter }
      spacing: 20
      SetTap { visible: root.sub; icon: "arrow_back"; label: "Back"; tone: "tonal"; toggle: true; fill: Theme.high; ink: Theme.dim; onClicked: root.back() }
      Say { id: name; Layout.fillWidth: true; text: root.title; pt: 22; weight: Font.Medium; Accessible.role: Accessible.Heading; Accessible.name: text }
    }
  }
  SetFade {
    id: flick
    anchors { fill: parent; topMargin: top.height + 16 }
    topMargin: 16; bottomMargin: 28
    contentHeight: col.implicitHeight
    ColumnLayout {
      id: col
      width: Math.min(800, flick.width); x: Math.round((flick.width - width) / 2)
      spacing: 2
      Repeater {
        model: root.p?.body ?? []
        SetBlock { required property var modelData; required property int index; b: modelData; first: index === 0; glued: root.p.body[index + 1]?.join ?? false; onGo: (id, at) => root.go(id, at) }
      }
    }
  }
}
