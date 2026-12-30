import QtQuick
import QtQuick.Layouts
import Quickshell
// A month. Used by the calendar panel and the sidebar.
ColumnLayout {
  id: cal
  property int off: 0
  property int cell: 40
  spacing: 8
  SystemClock { id: now; precision: SystemClock.Hours }
  readonly property date month: new Date(now.date.getFullYear(), now.date.getMonth() + off, 1)
  readonly property int first: Cfg.o.date.first
  RowLayout {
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
