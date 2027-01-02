import QtQuick
import Quickshell
import qs.core
import qs.ui
import "../core/Places.js" as Places

// The settings app. Settings and defaults are in Schema.js, which page shows what is in Places.js,
// and every piece of the window is a Set*.qml file.
Scope {
  id: root
  property string page: "wallpapers"
  property string at: ""               // a row to scroll to once the page is there
  readonly property var win: ld.item      // null while closed
  function show() { ld.active = true }
  function toggle() { ld.active = !ld.active }
  // A page, one of the old page ids, or a setting's key such as bar.size.
  function go(id) { const p = Places.place(id); if (p) open(p.page, p.at) }
  function open(id, at) { page = id; root.at = at; win?.open(id, at) }
  LazyLoader {
    id: ld
    FloatingWindow {
      id: win
      title: "Settings"
      // Tall enough for the top of the Bar page, its picture, looks and their options, if the screen is.
      function tall() { const h = screen?.height ?? Quickshell.screens[0]?.height ?? 1080; return Math.max(500, Math.round(Math.min(h * 0.86, Math.max(h * 0.7, 930)))) }
      implicitHeight: tall(); implicitWidth: Math.max(800, Math.round(tall() * 1.6))
      minimumSize: Qt.size(800, 500)
      color: Theme.glass
      onVisibleChanged: if (!visible) ld.active = false
      Component.onCompleted: { Sys.refreshLists(); pages.show(root.page, root.at) }      // the lists: finds themes installed since the shell started
      function open(id, at) { nav.text = ""; pages.show(id, at) }
      Item {
        id: face
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: pages.back()
        Shortcut { sequences: ["Ctrl+F"]; onActivated: nav.search() }
        Shortcut { sequences: ["Alt+Left"]; onActivated: pages.back() }
        TapHandler { onTapped: face.forceActiveFocus() }
        // The border around the content and the corner of the close button, as one surface.
        Melt {
          anchors.fill: parent
          fill: Theme.tint(Theme.low, Theme.opacity)
          corner: 12; round_: Math.min(16, Math.max(1, Theme.radius))
          hole: Qt.vector4d(nav.width + 32, 12, width - 12, height - 12)
          d0: Qt.vector4d(width - 36, 0, width, 32)
        }
        Item {
          id: shut
          anchors { right: parent.right; rightMargin: 4 } y: 2; width: 28; height: 28
          activeFocusOnTab: true
          Accessible.role: Accessible.Button; Accessible.name: "Close settings"; Accessible.onPressAction: root.toggle()
          Keys.onReturnPressed: root.toggle()
          Keys.onSpacePressed: root.toggle()
          Icon { anchors.centerIn: parent; name: "close"; size: 24; color: sm.containsMouse ? Theme.bad : Theme.dim; scale: sm.pressed ? 0.8 : 1; Behavior on scale { Move { base: 440 } } Behavior on color { ColorAnimation { duration: Theme.ms(300) } } }
          Rectangle { anchors.fill: parent; radius: 10; color: "transparent"; visible: parent.activeFocus; border.width: 2; border.color: Theme.accent }
          MouseArea { id: sm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.toggle() }
        }
        SetNav {
          id: nav
          x: 16; y: 16; width: Math.min(600, Math.round(face.width / 3)); height: face.height - 32
          page: Places.chain(root.page)[0]
          onGo: (id) => root.open(id, "")
          onDown: found.focusFirst()
          onEnter: found.enter()
        }
        Item {
          id: room
          anchors { fill: parent; leftMargin: nav.width + 60; topMargin: 28; rightMargin: 28; bottomMargin: 28 }
          SetPages { id: pages; anchors.fill: parent; visible: opacity > 0; opacity: nav.searching ? 0 : 1; enabled: !nav.searching; onGo: (id, at) => root.open(id, at); Behavior on opacity { Ease {} } }
          SetFind { id: found; anchors.fill: parent; text: nav.text; visible: opacity > 0; opacity: nav.searching ? 1 : 0; enabled: nav.searching; onGo: (id, at) => root.open(id, at); Behavior on opacity { Ease {} } }
        }
      }
    }
  }
}
