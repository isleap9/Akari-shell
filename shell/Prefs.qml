import QtQuick
import QtQuick.Layouts
import Quickshell
import "Schema.js" as Schema

// The settings app. Pages and rows come from Schema.js; custom blocks from Heroes.qml.
Scope {
  id: root
  property string page: "displays"
  function show() { ld.active = true }
  function toggle() { ld.active = !ld.active }
  function go(id) { if (Schema.PAGES.some((p) => p.id === id)) page = id }
  LazyLoader {
    id: ld
    FloatingWindow {
      id: win
      title: "Settings"
      implicitWidth: 1180; implicitHeight: 820
      minimumSize: Qt.size(820, 520)
      color: Theme.glass
      onVisibleChanged: if (!visible) ld.active = false
      Component.onCompleted: Sys.refreshLists() // finds themes installed since the shell started
      property string q: ""
      readonly property var hits: {
        const t = q.trim().toLowerCase()
        if (!t) return []
        const out = []
        for (const p of Schema.PAGES) {
          if (p.n.toLowerCase().includes(t)) out.push({ p: p, r: null })
          for (const g of p.groups) for (const r of g.rows) if ((r.n + " " + r.s).toLowerCase().includes(t)) out.push({ p: p, r: r })
        }
        return out
      }
      RowLayout {
        anchors.fill: parent
        spacing: 0
        ColumnLayout {
          Layout.preferredWidth: 270; Layout.maximumWidth: 270; Layout.margins: 16
          spacing: 12
          Field { id: find; Layout.fillWidth: true; implicitHeight: 44; color: Theme.card; icon: "search"; hint: "Search settings"; onEdited: (t) => win.q = t; input.Keys.onEscapePressed: { text = ""; win.q = "" } }
          ListView {
            Layout.fillWidth: true; Layout.fillHeight: true
            clip: true; spacing: 2
            model: Schema.PAGES
            delegate: Rectangle {
              id: nav
              required property var modelData
              required property int index
              readonly property bool here: root.page === modelData.id && !win.q
              width: ListView.view.width; height: 52; radius: 26
              color: here ? Theme.secondC : "transparent"
              Ripple { area: nm }
              activeFocusOnTab: true
              border.width: activeFocus ? 2 : 0; border.color: Theme.fg
              Accessible.role: Accessible.PageTab; Accessible.name: modelData.n
              Keys.onReturnPressed: go(); Keys.onSpacePressed: go()
              function go() { find.text = ""; win.q = ""; root.page = modelData.id }
              Behavior on color { ColorAnimation { duration: Theme.ms(150) } }
              Row {
                x: 8; spacing: 14; anchors.verticalCenter: parent.verticalCenter
                Rectangle {
                  readonly property int tone: nav.index % 3
                  width: 36; height: 36; radius: 18; anchors.verticalCenter: parent.verticalCenter
                  color: nav.here ? Theme.accent : [Theme.primaryC, Theme.secondC, Theme.thirdC][tone]
                  Behavior on color { ColorAnimation { duration: Theme.ms(180) } }
                  Icon { anchors.centerIn: parent; size: 20; name: nav.modelData.icon; on: nav.here || nm.containsMouse; color: nav.here ? Theme.ink : [Theme.primaryInk, Theme.secondInk, Theme.thirdInk][parent.tone] }
                }
                Txt { anchors.verticalCenter: parent.verticalCenter; text: nav.modelData.n; weight: nav.here ? Font.Bold : Font.Medium; color: nav.here ? Theme.secondInk : Theme.fg }
              }
              MouseArea { id: nm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: nav.go() }
            }
          }
        }
        Rectangle {
          Layout.fillWidth: true; Layout.fillHeight: true
          Layout.margins: 12; Layout.leftMargin: 0
          radius: Theme.radius; color: "transparent"
          Flickable {
            id: flick
            anchors { fill: parent; margins: 4 }
            clip: true; contentHeight: col.height + 72
            boundsBehavior: Flickable.StopAtBounds
            ColumnLayout {
              id: col
              readonly property var p: Schema.PAGES.find((x) => x.id === root.page)
              x: Math.max(32, (flick.width - width) / 2); y: 32
              width: Math.min(flick.width - 64, 820)
              spacing: 22
              RowLayout {
                spacing: 18
                MShape {
                  size: 60; color: Theme.primaryC; turn: win.q ? 0 : Schema.PAGES.indexOf(col.p) * 40
                  Behavior on turn { Move { base: 600 } }
                  Icon { anchors.centerIn: parent; name: win.q ? "search" : col.p.icon; size: 30; on: true; color: Theme.primaryInk }
                }
                Txt { text: win.q ? "Results" : col.p.n; font.pixelSize: Theme.size + 21; weight: Font.DemiBold }
              }
              Txt { visible: win.q && !win.hits.length; text: "No settings match"; color: Theme.dim }
              Loader { Layout.fillWidth: true; visible: active; active: !win.q && !!col.p.hero; sourceComponent: active ? heroes.parts[col.p.hero] : null }
              Repeater {
                model: win.q ? [{ n: "", rows: win.hits }] : col.p.groups
                ColumnLayout {
                  id: grp
                  required property var modelData
                  Layout.fillWidth: true
                  spacing: 10
                  Txt { visible: text; text: grp.modelData.n; step: -1; weight: Font.Bold; color: Theme.accent }
                  Card {
                    Repeater {
                      model: grp.modelData.rows
                      Row0 {
                        required property var modelData
                        r: win.q ? modelData.r ?? ({ n: modelData.p.n, s: "Page", t: "link" }) : modelData
                        from: win.q ? modelData.p : null
                        onOpen: (id) => { find.text = ""; win.q = ""; root.page = id }
                      }
                    }
                  }
                }
              }
            }
          }
          Connections { target: root; function onPageChanged() { flick.contentY = 0; enter.restart() } }
          NumberAnimation { id: enter; target: col; property: "y"; from: 50; to: 32; duration: Theme.ms(360); easing.type: Easing.OutCubic }
        }
      }
      Heroes { id: heroes; visible: false }
    }
  }
}
