import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.core
import qs.ui
// A month. Used by the calendar panel and the sidebar.
ColumnLayout {
  id: cal
  property int off: 0
  property int cell: 40
  spacing: 8
  SystemClock { id: now; precision: SystemClock.Hours }
  readonly property date month: new Date(now.date.getFullYear(), now.date.getMonth() + off, 1)
  readonly property int first: Cfg.o.date.first
  property string pick: ""          // the day whose note is open
  readonly property var notes: Cfg.o.days
  function key(d) { return Qt.formatDate(d, "yyyy-MM-dd") }
  function note(k, t) { const n = Object.assign({}, notes); if (t.trim()) n[k] = t.trim(); else delete n[k]; Cfg.set("days", n) }
  RowLayout {
    visible: cal.pick !== ""
    Field { id: nf; Layout.fillWidth: true; implicitHeight: 34; icon: "edit_note"; hint: cal.pick ? "Note for " + Qt.formatDate(new Date(cal.pick + "T12:00"), "d MMMM") : ""; input.Keys.onReturnPressed: { cal.note(cal.pick, text); cal.pick = "" } }
    Btn { h: 34; flat: true; icon: "check"; Accessible.name: "Save the note"; onClicked: { cal.note(cal.pick, nf.text); cal.pick = "" } }
  }
  RowLayout {
    visible: cal.pick === ""
    Txt { text: Qt.formatDate(cal.month, "MMMM yyyy"); weight: Font.Bold; Layout.fillWidth: true }
    Btn { h: 34; flat: true; icon: "today"; visible: cal.off !== 0; onClicked: cal.off = 0 }
    Btn { h: 34; flat: true; icon: "chevron_left"; onClicked: cal.off-- }
    Btn { h: 34; flat: true; icon: "chevron_right"; onClicked: cal.off++ }
  }
  Grid {
    Layout.fillWidth: true
    columns: 7
    Repeater {
      model: 49
      Item {
        required property int index
        readonly property bool head: index < 7
        readonly property date d: new Date(cal.month.getFullYear(), cal.month.getMonth(), 1 - (cal.month.getDay() - cal.first + 7) % 7 + index - 7)
        readonly property bool today: !head && d.toDateString() === now.date.toDateString()
        readonly property bool other: !head && d.getMonth() !== cal.month.getMonth()
        width: Math.floor(cal.width / 7); height: head ? Math.round(cal.cell * 0.7) : cal.cell
        readonly property string k: cal.key(d)
        Rectangle { visible: !head && (cal.pick === k || dm.containsMouse) && !today; anchors.centerIn: parent; width: cal.cell; height: cal.cell; radius: width / 2; color: Theme.secondC }
        MouseArea { id: dm; enabled: !head; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { cal.pick = k; nf.text = cal.notes[k] ?? ""; nf.input.forceActiveFocus() } }
        Rectangle { z: 1; visible: !head && !!cal.notes[k]; width: 5; height: 5; radius: 3; color: today ? Theme.ink : Theme.accent; anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 4 } }
        MShape { visible: today; anchors.centerIn: parent; size: cal.cell; color: Theme.accent }
        Txt {
          anchors.centerIn: parent; step: -1
          text: head ? Qt.formatDate(new Date(2023, 0, 1 + cal.first + index), "ddd").slice(0, 2) : d.getDate()
          color: today ? Theme.ink : head || other ? Theme.dim : Theme.fg
          opacity: other ? 0.55 : 1
          weight: today || head ? Font.Bold : Font.Normal
        }
      }
    }
  }
}
