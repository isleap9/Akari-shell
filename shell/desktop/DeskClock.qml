import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import qs.core
import qs.ui

// The clock on the wallpaper, like Caelestia's desktop clock: hours and minutes, a bar, then the date.
Item {
  id: root
  readonly property var c: Cfg.o.desk
  readonly property real s: (c.scale ?? 1) * itemScale
  property Item wallpaper: null
  property real itemScale: 1
  property real drift: 0
  onDriftChanged: if (blur) measure()
  property rect wallRect: Qt.rect(0, 0, 0, 0)
  readonly property bool bg: c.bg
  readonly property bool blur: bg && c.blur && wallpaper !== null
  readonly property bool shadow: c.shadow
  readonly property bool light: Theme.dark ? !!c.invert : !c.invert
  readonly property color primary: light ? Theme.primaryC : Theme.accent
  readonly property color secondary: light ? Theme.secondC : Theme.second
  readonly property color tertiary: light ? Theme.thirdC : Theme.third
  readonly property bool twelve: Cfg.o.bar.clock.includes("AP")
  SystemClock { id: clock; precision: SystemClock.Minutes }
  readonly property string hour: Qt.formatDateTime(clock.date, twelve ? "hh" : "HH")
  readonly property string minute: Qt.formatDateTime(clock.date, "mm")
  readonly property string ampm: Qt.formatDateTime(clock.date, "AP")
  readonly property bool plain: !["stacked", "line", "analog", "outline", "thin", "words", "fill"].includes(c.clock)
  implicitWidth: (plain ? layout.implicitWidth : styled.implicitWidth) + 64 * s
  implicitHeight: (plain ? layout.implicitHeight : styled.implicitHeight) + 32 * s
  visible: c.on

  onXChanged: measure()
  onYChanged: measure()
  onWidthChanged: measure()
  onHeightChanged: measure()
  onWallpaperChanged: measure()
  onItemScaleChanged: measure()
  function measure() {
    if (!wallpaper) { wallRect = Qt.rect(0, 0, 0, 0); return }
    const a = root.mapToItem(wallpaper, 0, 0), b = root.mapToItem(wallpaper, root.width, root.height)
    wallRect = Qt.rect(a.x, a.y, b.x - a.x, b.y - a.y)
  }
  Component.onCompleted: Qt.callLater(measure)

  Item {
    id: box
    anchors.fill: parent
    layer.enabled: root.shadow
    layer.effect: MultiEffect {
      shadowEnabled: true; blurMax: Math.max(2, Math.min(64, Math.round(32 * root.itemScale)))
      shadowColor: "black"
      shadowOpacity: Math.max(0, Math.min(1, Cfg.o.desk.shadowOpacity / 100))
      shadowBlur: Math.max(0, Math.min(1, Cfg.o.desk.shadowBlur))
    }

    Loader {
      anchors.fill: parent
      active: root.blur
      sourceComponent: MultiEffect {
        source: ShaderEffectSource { sourceItem: root.wallpaper; sourceRect: root.wallRect; live: true }
        maskSource: plate
        maskEnabled: true
        blurEnabled: true
        blur: 1
        blurMax: 64
        autoPaddingEnabled: false
      }
    }

    Rectangle {
      id: plate
      visible: root.bg
      anchors.fill: parent
      radius: 28 * root.s
      opacity: Cfg.o.desk.opacity / 100
      color: Theme.surface
      layer.enabled: root.blur
    }

    Column {
      id: styled
      visible: !root.plain; anchors.centerIn: parent; spacing: 10 * root.s
      ClockFace { anchors.horizontalCenter: parent.horizontalCenter; kind: root.c.clock; s: root.s * 0.8; parts: [root.hour, root.minute]; date: clock.date; one: root.primary; two: root.secondary }
      Say { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDate(clock.date, "dddd d MMMM") + (root.twelve && root.c.clock !== "analog" ? "  " + root.ampm : ""); pt: 16 * root.s; weight: Font.DemiBold; color: root.primary }
    }

    RowLayout {
      id: layout
      visible: root.plain
      anchors.centerIn: parent
      spacing: 16 * root.s

      RowLayout {
        spacing: 8 * root.s
        Say { text: root.hour; pt: 84 * root.s; weight: Font.Bold; color: root.primary }
        Say { text: ":"; pt: 84 * root.s; color: root.tertiary; opacity: 0.8; Layout.topMargin: -24 * root.s }
        Say { text: root.minute; pt: 84 * root.s; weight: Font.Bold; color: root.secondary }
        Say { visible: root.twelve; text: root.ampm; pt: 16 * root.s; color: root.secondary; Layout.alignment: Qt.AlignTop; Layout.topMargin: 22.4 * root.s }
      }

      Rectangle {
        Layout.fillHeight: true
        Layout.preferredWidth: 4 * root.s
        Layout.topMargin: 16 * root.s
        Layout.bottomMargin: 16 * root.s
        radius: width / 2
        color: root.primary
        opacity: 0.8
      }

      ColumnLayout {
        spacing: 0
        Say { text: Qt.formatDate(clock.date, "MMMM").toUpperCase(); pt: 16 * root.s; font.letterSpacing: 4 * root.itemScale; weight: Font.Bold; color: root.secondary }
        Say { text: Qt.formatDate(clock.date, "dd"); pt: 28 * root.s; font.letterSpacing: 2 * root.itemScale; weight: Font.Medium; color: root.primary }
        Say { text: Qt.formatDate(clock.date, "dddd"); pt: 16 * root.s; font.letterSpacing: 2 * root.itemScale; color: root.secondary }
      }
    }
  }
}
