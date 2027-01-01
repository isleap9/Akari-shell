import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Notifications
import qs.core
import qs.services
import qs.ui

// Notifications on the frame: one card per app, a line each until you unfold it. A click or a pull down unfolds it,
// a flick sideways or the middle button puts it away.
Rectangle {
  id: root
  property var list: []            // newest first
  readonly property var n: list[0] ?? null
  readonly property bool one: list.length < 2
  readonly property bool critical: list.some((x) => x?.urgency === NotificationUrgency.Critical)
  property bool wide: false
  signal closed()
  function drop() { for (const x of list.slice()) x?.dismiss() }
  function plain(s) { return Notifs.plain(s) }
  implicitHeight: Math.max(42, col.implicitHeight) + 24
  radius: 16; color: critical && (one || !wide) ? Theme.secondC : Theme.card; clip: true
  Behavior on implicitHeight { Move { base: 440 } }
  opacity: 1 - Math.min(0.8, Math.abs(x) / Math.max(1, width))
  Behavior on x { enabled: !flick.active; Move { base: 440 } }
  DragHandler { id: flick; yAxis.enabled: false; onActiveChanged: if (!active) { if (Math.abs(root.x) > root.width * 0.3) root.closed(); else root.x = 0 } }
  TapHandler { acceptedButtons: Qt.MiddleButton; onTapped: root.closed() }
  TapHandler { onTapped: root.wide = !root.wide }

  // When each one came, kept by Notifs.qml.
  readonly property real came: Notifs.at(root.n)
  property string ago: "now"
  function age() {
    const m = Math.floor((Date.now() - root.came) / 60000)
    if (m < 1) return "now"
    if (m < 60) return m + "m"
    const h = Math.floor(m / 60)
    return h < 24 ? h + "h" : Math.floor(h / 24) + "d"
  }
  function updateAge() { root.ago = root.age() }
  onCameChanged: updateAge()
  Component.onCompleted: updateAge()
  Timer { interval: 30000; repeat: true; running: true; onTriggered: root.updateAge() }

  FrameFace { x: 12; y: 12 + (root.wide && !root.one ? 28 : 0); n: root.n; Behavior on y { Move { base: 440 } } }
  Column {
    id: col
    x: 66; y: 12; width: parent.width - 78; spacing: root.wide ? 4 : 0
    Item {
      width: parent.width; height: 24
      Say { visible: !root.one || root.wide; anchors.verticalCenter: parent.verticalCenter; width: when.x - 8; text: root.n?.appName ?? ""; color: Theme.dim }
      Say { visible: root.one && !root.wide; anchors.verticalCenter: parent.verticalCenter; width: when.x - 8; text: root.n?.summary || root.n?.appName || ""; color: root.critical ? Theme.secondInk : Theme.fg }
      Say { id: when; anchors { right: pill.left; rightMargin: 8; verticalCenter: parent.verticalCenter } text: root.ago; opacity: root.wide && !root.one ? 0 : 1; color: root.critical ? Theme.second : Theme.line }
      Rectangle {
        id: pill
        readonly property color ink: root.critical && !root.one ? Theme.ink : Theme.dim
        anchors.right: parent.right; width: root.one ? 24 : pr.implicitWidth + 16; height: 24; radius: 12; color: root.one ? "transparent" : root.critical ? Theme.accent : Theme.high
        Ripple { area: pm; ink: pill.ink }
        Row { id: pr; anchors.centerIn: parent; spacing: 4; Say { visible: !root.one; text: root.list.length; color: pill.ink } Icon { name: "expand_more"; size: 20; color: pill.ink; rotation: root.wide ? 180 : 0; Behavior on rotation { Move { base: 440 } } } }
        MouseArea { id: pm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.wide = !root.wide }
      }
    }
    Repeater {
      model: root.wide ? root.list : root.list.slice(0, 3)
      Rectangle {
        id: it
        required property var modelData
        required property int index
        readonly property bool hot: modelData?.urgency === NotificationUrgency.Critical
        readonly property real pad: root.wide && !root.one ? 12 : 0
        width: col.width; height: root.wide ? Math.max(root.one ? 0 : 50, full.implicitHeight + pad * 2) : 20; radius: 12
        color: root.wide && !root.one ? (hot ? Theme.secondC : Theme.high) : "transparent"
        FrameFace { visible: root.wide && it.index > 0; x: -54; y: 4; n: it.modelData }
        Row {
          visible: !root.wide; spacing: 8
          Say { id: t1; visible: !root.one; width: Math.min(implicitWidth, it.width * 0.6); text: it.modelData?.summary ?? ""; color: it.hot ? Theme.secondInk : Theme.fg }
          Say { width: it.width - (t1.visible ? t1.width + 8 : 0); text: root.plain(it.modelData?.body).replace(/\n/g, " "); color: it.hot ? Theme.second : Theme.dim }
        }
        ColumnLayout {
          id: full
          visible: root.wide; x: it.pad; y: it.pad; width: it.width - it.pad * 2; spacing: 4
          Say { Layout.fillWidth: true; text: it.modelData?.summary ?? ""; wrapMode: Text.Wrap; color: it.hot ? Theme.secondInk : Theme.fg }
          Say { Layout.fillWidth: true; visible: !!text; text: root.plain(it.modelData?.body); wrapMode: Text.Wrap; maximumLineCount: 12; color: it.hot ? Theme.second : Theme.dim }
          FrameKeys { Layout.fillWidth: true; Layout.topMargin: 8; n: it.modelData; onDropped: if (root.one) root.closed() }
        }
      }
    }
    Item {
      readonly property string code: Notifs.code(root.n)
      visible: !!code; width: parent.width; height: cc.height + 6
      Pad {
        id: cc
        y: 6; tone: "tonal"; size: 18; pad: 4; pt: 11; icon: done.running ? "check" : "content_copy"; text: done.running ? "Copied" : "Copy " + parent.code
        onClicked: { Notifs.copyCode(parent.code); done.restart() }
        Timer { id: done; interval: 2000 }
      }
    }
    // Only when it is unfolded, so it can't be hit by accident.
    Pad {
      readonly property string app: Notifs.named(root.n)
      readonly property bool quiet: Notifs.mode(app) === "quiet"
      visible: root.wide && !!root.n && Notifs.mode(app) !== "off"
      tone: "text"; size: 18; pad: 4; pt: 11; ink: root.critical && root.one ? Theme.second : Theme.dim
      icon: quiet ? "notifications_active" : "notifications_paused"; text: quiet ? "Show popups again" : "No popups from this app"
      onClicked: Notifs.tune(app, quiet ? "" : "quiet")
    }
  }
}
