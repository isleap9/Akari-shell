import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Notifications

// A notification on the frame: one line until you unfold it. Middle click or flick it sideways to dismiss it.
Rectangle {
  id: root
  required property var n
  property bool wide: critical
  readonly property bool critical: n?.urgency === NotificationUrgency.Critical
  readonly property string pic: !n ? "" : n.image || (n.appIcon ? Quickshell.iconPath(n.appIcon, true) : "")
  readonly property color ink: critical ? Theme.badInk : Theme.fg
  readonly property string body: (n?.body || "").replace(/<[^>]+>/g, "")
  readonly property date came: new Date()
  property string ago: "now"
  signal closed()
  implicitHeight: col.implicitHeight + 24
  radius: 18; color: critical ? Theme.badC : Theme.card
  clip: true
  Behavior on implicitHeight { Move { base: 340 } }
  Timer { interval: 60000; repeat: true; running: true; onTriggered: root.ago = Math.round((new Date() - root.came) / 60000) + "m" }
  opacity: 1 - Math.min(0.8, Math.abs(x) / width)
  Behavior on x { enabled: !flick.active; Move { base: 300 } }
  DragHandler { id: flick; yAxis.enabled: false; onActiveChanged: if (!active) { if (Math.abs(root.x) > root.width * 0.3) root.closed(); else root.x = 0 } }
  TapHandler { acceptedButtons: Qt.MiddleButton; onTapped: root.closed() }
  TapHandler { onTapped: root.wide = !root.wide }

  ClippingRectangle {
    x: 12; y: 12; width: 42; height: 42; radius: 21; color: root.critical ? Theme.bad : Theme.secondC
    Icon { visible: !root.pic; anchors.centerIn: parent; name: root.critical ? "priority_high" : "info"; on: true; size: 22; color: root.critical ? Theme.badC : Theme.secondInk }
    Image { visible: root.pic; anchors.fill: parent; source: root.pic; fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(84, 84); asynchronous: true }
  }
  Column {
    id: col
    x: 66; y: 12; width: parent.width - 66 - 44; spacing: 3
    Txt { visible: root.wide && !!text; width: parent.width; text: (root.n?.appName ?? "") + "  •  " + root.ago; step: -2; color: root.critical ? root.ink : Theme.dim }
    Txt { width: parent.width; text: (root.n?.summary || root.n?.appName || "") + (root.wide ? "" : "  •  " + root.ago); weight: Font.Medium; color: root.ink }
    Txt { visible: !!text; width: parent.width; text: root.wide ? root.body : root.body.replace(/\n/g, " "); step: -1; color: root.critical ? root.ink : Theme.dim; wrapMode: root.wide ? Text.Wrap : Text.NoWrap; maximumLineCount: root.wide ? 8 : 1 }
    Flow {
      visible: root.wide; width: parent.width; spacing: 6; topPadding: 6
      Btn { h: 32; icon: "close"; Accessible.name: "Dismiss"; onClicked: { root.closed(); root.n?.dismiss() } }
      Repeater { model: root.n?.actions ?? []; Btn { required property var modelData; h: 32; text: modelData.text; onClicked: modelData.invoke() } }
    }
  }
  Btn { anchors { right: parent.right; top: parent.top; margins: 8 } h: 30; flat: true; ink: root.ink; icon: root.wide ? "expand_less" : "expand_more"; onClicked: root.wide = !root.wide }
}
