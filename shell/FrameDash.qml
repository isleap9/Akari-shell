import QtQuick

// The dashboard of the frame bar. Every tab has its own size, and the drawer flows from one to the next.
Item {
  id: root
  required property var bar
  readonly property var tabs: [["today", "dashboard", "Dashboard"], ["media", "queue_music", "Media"], ["perf", "speed", "Performance"], ["weather", "cloud", "Weather"]]
  readonly property int now: Math.max(0, tabs.findIndex((t) => t[0] === Cfg.o.dash))
  function go(i) { if (tabs[i]) Cfg.set("dash", tabs[i][0]) }
  implicitWidth: page.implicitWidth + 32; implicitHeight: page.y + page.implicitHeight + 16

  // ---- tabs ----
  Item {
    id: head
    readonly property real each: width / root.tabs.length
    x: 16; y: 11; width: parent.width - 32; height: 53
    Repeater {
      id: heads
      model: root.tabs
      Item {
        id: tab
        required property var modelData
        required property int index
        readonly property bool here: index === root.now
        readonly property color ink: here ? Theme.accent : Theme.dim
        readonly property real wide: Math.max(24, name.implicitWidth)
        x: index * head.each; width: head.each; height: 44
        Rectangle { anchors { fill: parent; topMargin: -5; bottomMargin: -5 } radius: 12; color: "transparent"; clip: true; Ripple { area: tm; ink: tab.here ? Theme.accent : Theme.fg } }
        Icon { anchors.horizontalCenter: parent.horizontalCenter; name: tab.modelData[1]; on: tab.here; size: 24; color: tab.ink }
        Say { id: name; anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom } text: tab.modelData[2]; color: tab.ink }
        MouseArea { id: tm; anchors { fill: parent; topMargin: -5; bottomMargin: -5 } hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onPressed: root.go(tab.index); onWheel: (e) => root.go(root.now + (e.angleDelta.y > 0 ? -1 : 1)) }
      }
    }
    Item {
      clip: true; y: 49; height: 3; width: heads.count > root.now ? heads.itemAt(root.now)?.wide ?? 80 : 80
      x: head.each * (root.now + 0.5) - width / 2
      Behavior on x { Move { base: 440 } }
      Behavior on width { Move { base: 440 } }
      Rectangle { width: parent.width; height: 6; radius: 3; color: Theme.accent }
    }
    Rectangle { y: 52; width: parent.width; height: 1; color: Theme.faint }
  }
  Loader {
    id: page
    anchors.horizontalCenter: parent.horizontalCenter; y: 80
    sourceComponent: [today, media, perf, sky][root.now]
    property int was: root.now
    transform: Translate { id: slide }
    onLoaded: { slide.x = root.now === was ? 0 : root.now > was ? 90 : -90; was = root.now; show.restart() }
    ParallelAnimation {
      id: show
      NumberAnimation { target: page; property: "opacity"; from: 0; to: 1; duration: Theme.ms(300); easing.type: Easing.OutCubic }
      Move { target: slide; property: "x"; to: 0; base: 440 }
    }
  }

  Component { id: today; FrameToday { bar: root.bar } }
  Component { id: media; FrameMedia { bar: root.bar } }
  Component { id: perf; FramePerf { bar: root.bar } }
  Component { id: sky; FrameSky { bar: root.bar } }
}
