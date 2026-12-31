import QtQuick
import Quickshell
import qs.core
import qs.services
import qs.ui
// Notifications grouped by app, or the history. Used by the sidebar and the quick settings panel.
ListView {
  id: root
  property bool past: false
  property var open: []            // apps you unfolded
  clip: true; spacing: 8; boundsBehavior: Flickable.StopAtBounds
  model: ScriptModel { values: root.past ? Notifs.past : Notifs.groups; objectProp: root.past ? "at" : "app" }
  delegate: Loader {
    id: ld
    required property var modelData
    width: ListView.view.width
    sourceComponent: root.past ? old : group
    Component {
      id: old
      Column {
        readonly property var d: ld.modelData
        leftPadding: 10; topPadding: 4; bottomPadding: 4
        Txt { width: ld.width - 20; text: (d.app ? d.app + ", " : "") + (new Date(d.at).toDateString() === new Date().toDateString() ? "" : Qt.formatDate(new Date(d.at), "ddd d MMM") + " ") + Qt.formatTime(new Date(d.at), Cfg.o.bar.clock.replace(":ss", "")); step: -4; color: Theme.dim }
        Txt { width: ld.width - 20; text: d.title; step: -1; weight: Font.DemiBold }
        Txt { width: ld.width - 20; visible: text; text: d.body; step: -2; color: Theme.dim; wrapMode: Text.Wrap; maximumLineCount: 2 }
      }
    }
    Component {
      id: group
      Column {
        id: g
        readonly property var list: Notifs.groups.find((x) => x.app === ld.modelData?.app)?.list ?? []
        readonly property bool wide: root.open.includes(ld.modelData?.app)
        spacing: 3
        Item {
          visible: g.list.length > 1; width: ld.width; height: 34
          Txt { x: 8; width: parent.width - 150; anchors.verticalCenter: parent.verticalCenter; text: ld.modelData?.app ?? ""; step: -2; weight: Font.Bold; color: Theme.dim }
          Row {
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            Btn { h: 30; flat: true; text: g.wide ? "Fold" : (g.list.length - 1) + " more"; tail: g.wide ? "expand_less" : "expand_more"; onClicked: root.open = g.wide ? root.open.filter((a) => a !== ld.modelData.app) : root.open.concat([ld.modelData.app]) }
            Btn { h: 30; flat: true; icon: "close"; Accessible.name: "Clear these"; onClicked: { for (const n of g.list.slice()) n.dismiss() } }
          }
        }
        Repeater {
          model: ScriptModel { values: g.wide ? g.list : g.list.slice(0, 1) }
          Notif {
            required property var modelData
            required property int index
            readonly property int last: g.wide ? g.list.length - 1 : 0
            n: modelData; width: ld.width; color: critical ? Theme.badC : Theme.high
            topLeftRadius: index === 0 ? 18 : 5; topRightRadius: topLeftRadius
            bottomLeftRadius: index === last ? 18 : 5; bottomRightRadius: bottomLeftRadius
          }
        }
      }
    }
  }
  displaced: Transition { Move { property: "y"; base: 280 } }
}
