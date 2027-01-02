import QtQuick
import qs.core
// The clock styles that the wallpaper and the lock screen share: big stacked numbers, one line, or hands on a Material shape.
// sddm/Main.qml draws them too: change both. The styles in ClockMore.qml are shared with it.
Item {
  id: root
  property string kind: "stacked"
  property var parts: ["", ""]         // hours and minutes, as text
  property date date                   // for the hands
  property real s: 1
  property color one: Theme.dark ? Theme.accent : Theme.primaryC
  property color two: Theme.dark ? Theme.second : Theme.secondC
  readonly property bool more: ["outline", "thin", "words", "fill"].includes(kind)
  implicitWidth: more ? extra.item?.implicitWidth ?? 0 : kind === "analog" ? 300 * s : kind === "line" ? line.implicitWidth : Math.max(h.implicitWidth, m.implicitWidth)
  implicitHeight: more ? extra.item?.implicitHeight ?? 0 : kind === "analog" ? 300 * s : kind === "line" ? 150 * s : 316 * s
  Loader { id: extra; active: root.more; sourceComponent: ClockMore { kind: root.kind; parts: root.parts; date: root.date; s: root.s; one: root.one; two: root.two; family: Theme.font; axis: family === "Google Sans" } }
  component Digits: Txt { font.pixelSize: 208 * root.s; font.features: ({ tnum: 1 }); weight: Font.Black; anchors.horizontalCenter: parent.horizontalCenter }
  Digits { id: h; visible: root.kind === "stacked"; text: root.parts[0]?.padStart(2, "0") ?? ""; color: root.one; anchors.verticalCenter: parent.top; anchors.verticalCenterOffset: 78 * root.s }
  Digits { id: m; visible: root.kind === "stacked"; text: root.parts[1] ?? ""; color: root.two; anchors.verticalCenter: parent.top; anchors.verticalCenterOffset: 238 * root.s }
  Txt { id: line; visible: root.kind === "line"; anchors.centerIn: parent; text: root.parts.join(":"); font.pixelSize: 160 * root.s; font.features: ({ tnum: 1 }); weight: Font.Normal; color: root.one }
  Item {
    visible: root.kind === "analog"; anchors.fill: parent
    MShape { anchors.fill: parent; color: Theme.primaryC }
    Repeater {
      model: 12
      Item { required property int index; anchors.centerIn: parent; rotation: index * 30; Rectangle { readonly property real d: (parent.index % 3 ? 6 : 12) * root.s; x: -d / 2; y: -112 * root.s - d / 2; width: d; height: d; radius: d / 2; color: Theme.primaryInk; opacity: parent.index % 3 ? 0.45 : 1 } }
    }
    component Hand: Item { property real long; property real wide; property color color; anchors.centerIn: parent; Rectangle { x: -parent.wide / 2; y: -parent.long; width: parent.wide; height: parent.long + parent.wide / 2; radius: width / 2; color: parent.color } }
    Hand { long: 62 * root.s; wide: 20 * root.s; color: Theme.primaryInk; rotation: (root.date.getHours() % 12 + root.date.getMinutes() / 60) * 30 }
    Hand { long: 96 * root.s; wide: 12 * root.s; color: Theme.dark ? Theme.accent : Theme.third; rotation: root.date.getMinutes() * 6 }
    Rectangle { anchors.centerIn: parent; width: 10 * root.s; height: width; radius: width / 2; color: Theme.primaryC }
  }
}
