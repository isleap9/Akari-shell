import QtQuick
import QtQuick.Layouts
import qs.core
import qs.ui
// The card every settings row sits on. Cards of a group touch almost: only the first and last have big corners.
Rectangle {
  id: root
  property bool first: false
  property bool last: false
  property bool tap: false             // the whole card can be pressed
  property string key                  // what search and `page` look for
  property string label                // for screen readers
  property bool quiet: false           // focused by a click, so no ring
  readonly property alias pressed: m.pressed
  readonly property alias hovered: m.containsMouse
  signal clicked()
  function flash() { glow.restart() }
  Layout.fillWidth: true
  color: Theme.card
  topLeftRadius: first ? Theme.radius : Math.min(4, Theme.radius); topRightRadius: topLeftRadius
  bottomLeftRadius: last ? Theme.radius : Math.min(4, Theme.radius); bottomRightRadius: bottomLeftRadius
  activeFocusOnTab: tap && enabled
  onActiveFocusChanged: if (!activeFocus) quiet = false
  Accessible.role: tap ? Accessible.Button : Accessible.Grouping
  Accessible.name: label
  Accessible.onPressAction: if (tap) clicked()
  Keys.onReturnPressed: (e) => { if (tap) clicked(); else e.accepted = false }
  Keys.onEnterPressed: (e) => { if (tap) clicked(); else e.accepted = false }
  Keys.onSpacePressed: (e) => { if (tap) clicked(); else e.accepted = false }
  Rectangle {
    id: light
    anchors.fill: parent; color: Theme.accent; opacity: 0
    topLeftRadius: root.topLeftRadius; topRightRadius: root.topRightRadius; bottomLeftRadius: root.bottomLeftRadius; bottomRightRadius: root.bottomRightRadius
    SequentialAnimation { id: glow; Ease { target: light; property: "opacity"; to: 0.28 } PauseAnimation { duration: 500 } Ease { target: light; property: "opacity"; to: 0; slow: true; duration: Theme.ms(700) } }
  }
  SetWave { area: m; visible: root.tap }
  MouseArea { id: m; anchors.fill: parent; enabled: root.tap; hoverEnabled: root.tap; cursorShape: root.tap ? Qt.PointingHandCursor : Qt.ArrowCursor; onClicked: { root.quiet = true; root.forceActiveFocus(); root.clicked() } }
  SetFocus { on: root.activeFocus && !root.quiet }
}
