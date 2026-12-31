import QtQuick
import QtQuick.Layouts
import qs.core
import qs.services
import qs.ui

// Calendar, to-do, timer and notes, for both sidebars.
Item {
  id: root
  property string tab: "calendar"
  RowLayout {
    anchors.fill: parent
    spacing: 12
    Column {
      Layout.alignment: Qt.AlignVCenter; spacing: 4
      Repeater {
        model: [["calendar", "calendar_month", "Calendar"], ["todo", "task_alt", "To do"], ["reminders", "notifications_active", "Reminders"], ["timer", "timer", "Timer"], ["notes", "edit_note", "Notes"]]
        Item {
          id: tb
          required property var modelData
          readonly property bool here: root.tab === modelData[0]
          width: 60; height: 50
          Accessible.role: Accessible.PageTab
          Accessible.name: tb.modelData[2]
          Accessible.selected: tb.here
          Accessible.onPressAction: root.tab = tb.modelData[0]
          Rectangle { anchors.horizontalCenter: parent.horizontalCenter; width: tb.here ? 56 : 40; height: 32; radius: 16; color: tb.here ? Theme.secondC : "transparent"; Behavior on width { Move { base: 260 } } Icon { anchors.centerIn: parent; name: tb.modelData[1]; on: tb.here; color: tb.here ? Theme.secondInk : Theme.dim } Ripple { area: tabM } }
          Txt { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom } text: tb.modelData[2]; step: -4; weight: tb.here ? Font.Bold : Font.Medium; color: tb.here ? Theme.fg : Theme.dim }
          MouseArea { id: tabM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.tab = tb.modelData[0] }
        }
      }
    }
    Loader { Layout.fillWidth: true; Layout.fillHeight: true; sourceComponent: ({ calendar: calC, todo: todoC, reminders: remC, timer: timerC, notes: notesC })[root.tab] }
  }
  Component {
    id: notesC
    Rectangle {
      radius: 14; color: Theme.high
      Flickable {
        id: nf
        anchors { fill: parent; margins: 12 }
        clip: true; contentHeight: note.height; boundsBehavior: Flickable.StopAtBounds
        TextEdit {
          id: note
          width: nf.width; height: Math.max(implicitHeight, nf.height); wrapMode: TextEdit.Wrap; textFormat: TextEdit.PlainText
          color: Theme.fg; selectionColor: Theme.accent; selectedTextColor: Theme.ink; selectByMouse: true
          font.family: Theme.font; font.pixelSize: Theme.size - 1
          function flush() { if (text !== Cfg.o.notes) Cfg.set("notes", text) }
          Component.onCompleted: { text = Cfg.o.notes; cursorPosition = length; forceActiveFocus() }
          Component.onDestruction: flush()
          onTextChanged: if (text !== Cfg.o.notes) noteWait.restart()
          onCursorRectangleChanged: { const y = cursorRectangle.y, b = y + cursorRectangle.height; if (y < nf.contentY) nf.contentY = y; else if (b > nf.contentY + nf.height) nf.contentY = b - nf.height }
          Timer { id: noteWait; interval: 500; onTriggered: note.flush() }
        }
        Txt { visible: !note.length; text: "Write anything. It saves by itself."; color: Theme.dim; step: -1 }
      }
    }
  }
  Component { id: calC; Cal { cell: 35; spacing: 2 } }
  Component {
    id: todoC
    ColumnLayout {
      spacing: 6
      ListView {
        Layout.fillWidth: true; Layout.fillHeight: true; clip: true; spacing: 3
        model: Cfg.o.todo.length
        delegate: Rectangle {
          id: job
          required property int index
          readonly property var d: Cfg.o.todo[index] ?? ({ t: "", done: false })
          width: ListView.view.width; height: 40; radius: 12; color: Theme.high
          RowLayout {
            anchors { fill: parent; leftMargin: 4; rightMargin: 4 }
            spacing: 4
            Btn { h: 32; flat: true; icon: job.d.done ? "check_circle" : "radio_button_unchecked"; ink: job.d.done ? Theme.accent : Theme.dim; onClicked: Cfg.set("todo", Cfg.o.todo.map((x, i) => i === job.index ? { t: x.t, done: !x.done } : x)) }
            Txt { Layout.fillWidth: true; text: job.d.t; step: -1; font.strikeout: job.d.done; color: job.d.done ? Theme.dim : Theme.fg }
            Btn { h: 32; flat: true; icon: "close"; onClicked: Cfg.set("todo", Cfg.o.todo.filter((x, i) => i !== job.index)) }
          }
        }
        Txt { visible: !Cfg.o.todo.length; anchors.centerIn: parent; text: "Nothing to do"; color: Theme.dim }
      }
      Field { Layout.fillWidth: true; icon: "add"; hint: "Add a task"; input.Keys.onReturnPressed: { const t = text.trim(); if (t) { Cfg.set("todo", Cfg.o.todo.concat([{ t: t, done: false }])); text = "" } } }
    }
  }
  Component {
    id: remC
    ColumnLayout {
      spacing: 6
      ListView {
        Layout.fillWidth: true; Layout.fillHeight: true; clip: true; spacing: 3
        model: Reminders.sorted
        delegate: Rectangle {
          id: rem
          required property var modelData
          width: ListView.view.width; height: 44; radius: 12; color: Theme.high
          RowLayout {
            anchors { fill: parent; leftMargin: 8; rightMargin: 4 }
            spacing: 6
            Icon { name: "notifications_active"; size: 20; color: Theme.accent; on: true }
            ColumnLayout {
              Layout.fillWidth: true; spacing: 0
              Txt { Layout.fillWidth: true; text: rem.modelData.text; step: -1 }
              Txt { Layout.fillWidth: true; text: Reminders.stamp(rem.modelData.at); step: -3; color: Theme.dim }
            }
            Btn { h: 32; flat: true; icon: "close"; Accessible.name: "Delete reminder"; onClicked: Reminders.remove(rem.modelData.id) }
          }
        }
        Txt { visible: !Reminders.sorted.length; anchors.centerIn: parent; text: "No reminders"; color: Theme.dim }
      }
      Txt { Layout.fillWidth: true; visible: !Reminders.sorted.length; horizontalAlignment: Text.AlignHCenter; text: "Type in the launcher: tea in 10 min"; step: -3; color: Theme.dim }
    }
  }
  Component {
    id: timerC
    Item {
      Ring {
        id: dial
        anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 6 }
        size: 176; line: 9; value: Timers.left / Timers.total; color: Timers.rest ? Theme.third : Theme.accent
        Column {
          anchors.centerIn: parent
          Txt { anchors.horizontalCenter: parent.horizontalCenter; text: Math.floor(Timers.left / 60) + ":" + String(Timers.left % 60).padStart(2, "0"); font.pixelSize: 38; weight: Font.Bold; font.features: ({ tnum: 1 }) }
          Txt { anchors.horizontalCenter: parent.horizontalCenter; text: Timers.rest ? "Break" : "Focus"; color: Theme.dim }
        }
      }
      Row {
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 6 }
        spacing: 8
        Btn { h: 44; implicitWidth: 120; on: true; square: Timers.on; icon: Timers.on ? "pause" : "play_arrow"; text: Timers.on ? "Pause" : "Start"; onClicked: Timers.on = !Timers.on }
        Btn { h: 44; icon: "restart_alt"; onClicked: Timers.reset() }
        Btn { h: 44; icon: "skip_next"; onClicked: Timers.flip() }
      }
    }
  }
}
