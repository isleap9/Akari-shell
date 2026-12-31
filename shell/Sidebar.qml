import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

// Quick settings as a full-height sidebar: toggles, volume, notifications, and calendar, to-do and timer at the bottom.
Item {
  id: root
  required property var bar
  implicitWidth: 440; implicitHeight: 900
  Component.onCompleted: Bright.look()
  function page(id) { bar.close(); Sys.sh("qs -c akari ipc call shell page " + id) }
  property string up: ""
  FileView { path: "/proc/uptime"; onLoaded: { const m = Math.floor(parseFloat(text()) / 60), h = Math.floor(m / 60); root.up = "Up " + (h >= 24 ? Math.floor(h / 24) + "d " : "") + (h ? h % 24 + "h " : "") + m % 60 + "m" } }
  component Box: Rectangle { Layout.fillWidth: true; radius: 20; color: Theme.card }

  ColumnLayout {
    anchors { fill: parent; margins: 12 }
    spacing: 10
    RowLayout {
      spacing: 10; Layout.leftMargin: 6
      MShape { size: 40; color: Theme.primaryC; Txt { anchors.centerIn: parent; text: (Quickshell.env("USER") ?? "?").charAt(0).toUpperCase(); step: 3; weight: Font.Bold; color: Theme.primaryInk } }
      Txt { Layout.fillWidth: true; text: root.up; color: Theme.dim; step: -1 }
      Row {
        spacing: 3
        Btn { icon: "settings"; onClicked: root.page("bar") }
        Btn { icon: "lock"; onClicked: { root.bar.close(); Sys.lock() } }
        Btn { icon: "power_settings_new"; danger: true; onClicked: root.bar.open("session", null) }
      }
    }
    Box {
      implicitHeight: sl.implicitHeight + 20
      ColumnLayout {
        id: sl
        anchors { left: parent.left; right: parent.right; margins: 12; verticalCenter: parent.verticalCenter }
        spacing: 4
        Slide { Layout.fillWidth: true; h: 38; icon: Sys.volumeIcon; to: Sys.maxVolume; value: Sys.muted ? 0 : Sys.volume; onMoved: (v) => Sys.setVolume(v) }
        Slide { Layout.fillWidth: true; h: 38; visible: !!Sys.mic?.audio; icon: Sys.mic?.audio?.muted ? "mic_off" : "mic"; value: Sys.mic?.audio?.volume ?? 0; onMoved: (v) => Sys.mic.audio.volume = v }
        Repeater {
          model: Bright.screens.length
          RowLayout {
            id: br
            required property int index
            readonly property var d: Bright.screens[index]
            Layout.fillWidth: true; spacing: 10
            Slide { Layout.fillWidth: true; h: 38; icon: "brightness_medium"; value: br.d.v; onMoved: (v) => Bright.set(br.d.id, v) }
            Txt { visible: Bright.screens.length > 1; text: br.d.name; step: -3; color: Theme.dim; Layout.preferredWidth: 62 }
          }
        }
      }
    }
    Box {
      implicitHeight: tl.implicitHeight + 20
      Tiles { id: tl; tileH: 60; anchors { left: parent.left; right: parent.right; margins: 10; verticalCenter: parent.verticalCenter } onPage: (id) => root.page(id) }
    }
    Box {
      Layout.fillHeight: true; Layout.minimumHeight: 60
      ListView {
        id: list
        anchors { fill: parent; margins: 8; bottomMargin: 52 }
        clip: true; spacing: 3; boundsBehavior: Flickable.StopAtBounds
        model: ScriptModel { values: Notifs.all.slice().reverse() }
        delegate: Notif {
          required property var modelData
          required property int index
          n: modelData; width: ListView.view.width; color: critical ? Theme.badC : Theme.high
          topLeftRadius: index === 0 ? 16 : 5; topRightRadius: topLeftRadius
          bottomLeftRadius: index === ListView.view.count - 1 ? 16 : 5; bottomRightRadius: bottomLeftRadius
        }
        remove: Transition { NumberAnimation { property: "opacity"; to: 0; duration: Theme.ms(160) } }
        displaced: Transition { Move { property: "y"; base: 280 } }
      }
      Column {
        visible: !Notifs.count && parent.height > 170
        anchors { centerIn: parent; verticalCenterOffset: -20 }
        spacing: 10
        MShape { anchors.horizontalCenter: parent.horizontalCenter; size: 84; color: Theme.high; Icon { anchors.centerIn: parent; name: "notifications_active"; size: 40; color: Theme.dim } }
        Txt { anchors.horizontalCenter: parent.horizontalCenter; text: "Nothing new"; color: Theme.dim }
      }
      RowLayout {
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 8; leftMargin: 16 }
        spacing: 3
        Txt { Layout.fillWidth: true; text: Notifs.count === 1 ? "1 notification" : Notifs.count + " notifications"; step: -1; color: Theme.dim }
        Btn { h: 36; on: Cfg.o.notif.dnd; icon: Cfg.o.notif.dnd ? "notifications_off" : "notifications"; text: "Quiet"; onClicked: Cfg.toggle("notif.dnd") }
        Btn { h: 36; icon: "clear_all"; text: "Clear"; enabled: Notifs.count > 0; onClicked: Notifs.clear() }
      }
    }
    Box {
      id: tools
      property string tab: "calendar"
      implicitHeight: 316
      RowLayout {
        anchors { fill: parent; margins: 10 }
        spacing: 12
        Column {
          Layout.alignment: Qt.AlignVCenter; spacing: 6
          Repeater {
            model: [["calendar", "calendar_month", "Calendar"], ["todo", "task_alt", "To do"], ["timer", "timer", "Timer"], ["notes", "edit_note", "Notes"]]
            Item {
              id: tb
              required property var modelData
              readonly property bool here: tools.tab === modelData[0]
              width: 60; height: 56
              Rectangle { anchors.horizontalCenter: parent.horizontalCenter; width: tb.here ? 56 : 40; height: 32; radius: 16; color: tb.here ? Theme.secondC : "transparent"; Behavior on width { Move { base: 260 } } Icon { anchors.centerIn: parent; name: tb.modelData[1]; on: tb.here; color: tb.here ? Theme.secondInk : Theme.dim } Ripple { area: tabM } }
              Txt { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom } text: tb.modelData[2]; step: -4; weight: tb.here ? Font.Bold : Font.Medium; color: tb.here ? Theme.fg : Theme.dim }
              MouseArea { id: tabM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: tools.tab = tb.modelData[0] }
            }
          }
        }
        Loader { Layout.fillWidth: true; Layout.fillHeight: true; sourceComponent: ({ calendar: calC, todo: todoC, timer: timerC, notes: notesC })[tools.tab] }
      }
    }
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
          Component.onCompleted: { text = Cfg.o.notes; cursorPosition = length; forceActiveFocus() }
          onTextChanged: if (text !== Cfg.o.notes) Cfg.set("notes", text)
          onCursorRectangleChanged: { const y = cursorRectangle.y, b = y + cursorRectangle.height; if (y < nf.contentY) nf.contentY = y; else if (b > nf.contentY + nf.height) nf.contentY = b - nf.height }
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
