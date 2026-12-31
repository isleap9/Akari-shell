import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Widgets
// One widget on the wallpaper, and its handles while you arrange them.
Item {
  id: root
  required property var d
  readonly property bool edit: Desk.edit
  readonly property var parts: ({ clock, weather, media, system, calendar, todo, notes, wave, lyrics, photo })
  property real sizeNow: d.s
  width: Math.round((ld.item?.implicitWidth ?? 0) * sizeNow); height: Math.round((ld.item?.implicitHeight ?? 0) * sizeNow)
  readonly property real roomX: Math.max(1, parent.width - width)
  readonly property real roomY: Math.max(1, parent.height - height)
  x: Math.round(d.x * roomX); y: Math.round(d.y * roomY)
  Behavior on x { enabled: !mover.pressed; Move { base: 420 } }
  Behavior on y { enabled: !mover.pressed; Move { base: 420 } }
  component Plate: Rectangle { radius: 30; color: Theme.tint(Theme.bg, 0.94) }

  Loader { id: ld; sourceComponent: root.parts[root.d.t] ?? null; scale: root.sizeNow; transformOrigin: Item.TopLeft; visible: status === Loader.Ready; onLoaded: Qt.callLater(root.soften, item) }
  // Hinted text looks jagged once it is scaled. Icons stay hinted: their overlapping outlines show otherwise.
  function soften(i) { if (!i) return; if (i.renderType !== undefined && i.name === undefined) i.renderType = Text.QtRendering; for (const c of i.children) soften(c) }

  // ---- arranging ----
  Rectangle { visible: root.edit; anchors.fill: parent; anchors.margins: -8; radius: 24; color: mover.containsMouse ? Theme.tint(Theme.accent, 0.14) : "transparent"; border.width: 2; border.color: Theme.accent }
  MouseArea {
    id: mover
    visible: root.edit; anchors.fill: parent; hoverEnabled: true; cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor; preventStealing: true
    property point grab
    onPressed: (e) => grab = Qt.point(e.x, e.y)
    onPositionChanged: (e) => {
      if (!pressed) return
      const p = mapToItem(root.parent, e.x, e.y), snap = (v) => Math.round(v / 20) * 20
      root.x = Math.max(0, Math.min(root.roomX, snap(p.x - grab.x))); root.y = Math.max(0, Math.min(root.roomY, snap(p.y - grab.y)))
    }
    onReleased: { const nx = root.x / root.roomX, ny = root.y / root.roomY; root.x = Qt.binding(() => Math.round(root.d.x * root.roomX)); root.y = Qt.binding(() => Math.round(root.d.y * root.roomY)); Desk.put(root.d.id, { x: nx, y: ny }) }
  }
  Btn { visible: root.edit; h: 32; danger: true; icon: "close"; Accessible.name: "Remove"; anchors { right: parent.right; top: parent.top; margins: -20 } onClicked: Desk.drop(root.d.id) }
  Rectangle {
    visible: root.edit; width: 28; height: 28; radius: 14; color: Theme.accent; anchors { right: parent.right; bottom: parent.bottom; margins: -18 }
    Icon { anchors.centerIn: parent; name: "open_in_full"; size: 16; color: Theme.ink; rotation: 90 }
    MouseArea {
      anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.SizeFDiagCursor; preventStealing: true
      onPositionChanged: (e) => { if (!pressed) return; const p = mapToItem(root, e.x, e.y); root.sizeNow = Math.max(0.5, Math.min(3, Math.round(20 * p.x / Math.max(1, ld.item.implicitWidth)) / 20)) }
      onReleased: { const s = root.sizeNow, gx = root.x / root.roomX, gy = root.y / root.roomY; Desk.put(root.d.id, { s: s, x: Math.min(1, gx), y: Math.min(1, gy) }) }
    }
  }
  onDChanged: sizeNow = d.s

  Component { id: clock; DeskClock {} }
  Component {
    id: weather
    ClippingRectangle {
      implicitWidth: 300; implicitHeight: 150; radius: 30; color: Theme.primaryC
      MShape { size: 190; color: Theme.tint(Theme.primaryInk, 0.08); x: 160; y: -20 }
      Icon { name: Weather.icon; on: true; size: 78; color: Theme.primaryInk; anchors { right: parent.right; rightMargin: 24; verticalCenter: parent.verticalCenter } }
      Column {
        x: 24; anchors.verticalCenter: parent.verticalCenter
        Txt { text: Weather.ok ? Weather.now.t + "°" : "–"; font.pixelSize: 54; weight: Font.Bold; color: Theme.primaryInk }
        Txt { text: Weather.ok ? Weather.text : Weather.error || "Getting the weather"; weight: Font.Bold; color: Theme.primaryInk }
        Txt { visible: Weather.ok; text: Weather.days.length ? Weather.days[0].hi + "° / " + Weather.days[0].lo + "°  " + Weather.place : ""; step: -2; color: Theme.primaryInk }
      }
    }
  }
  Component {
    id: media
    Plate {
      id: mc
      readonly property var p: Media.player
      implicitWidth: 380; implicitHeight: 128
      Timer { running: mc.p?.isPlaying ?? false; interval: 1000; repeat: true; onTriggered: mc.p.positionChanged() }
      RowLayout {
        anchors { fill: parent; margins: 14 }
        spacing: 16
        ClippingRectangle {
          implicitWidth: 100; implicitHeight: 100; radius: 26; color: Theme.thirdC
          Icon { anchors.centerIn: parent; name: "music_note"; on: true; size: 42; color: Theme.thirdInk }
          Image { anchors.fill: parent; source: mc.p?.trackArtUrl ?? ""; asynchronous: true; fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(200, 200) }
        }
        ColumnLayout {
          spacing: 2
          Txt { Layout.fillWidth: true; text: mc.p?.trackTitle || "Nothing playing"; step: 1; weight: Font.Bold }
          Txt { Layout.fillWidth: true; text: mc.p?.trackArtist ?? ""; step: -1; color: Theme.dim }
          Rectangle { Layout.fillWidth: true; Layout.topMargin: 4; implicitHeight: 5; radius: 3; color: Theme.secondC; Rectangle { height: 5; radius: 3; color: Theme.accent; width: parent.width * Math.min(1, (mc.p?.position ?? 0) / Math.max(1, mc.p?.length ?? 1)) } }
          RowLayout {
            spacing: 6
            Btn { h: 36; flat: true; icon: "skip_previous"; enabled: mc.p?.canGoPrevious ?? false; onClicked: mc.p.previous() }
            Btn { h: 36; implicitWidth: 64; on: true; square: mc.p?.isPlaying ?? false; icon: mc.p?.isPlaying ? "pause" : "play_arrow"; enabled: mc.p?.canTogglePlaying ?? false; onClicked: mc.p.togglePlaying() }
            Btn { h: 36; flat: true; icon: "skip_next"; enabled: mc.p?.canGoNext ?? false; onClicked: mc.p.next() }
          }
        }
      }
    }
  }
  Component {
    id: system
    Plate {
      implicitWidth: 250; implicitHeight: 140
      Row {
        anchors.centerIn: parent; spacing: 24
        Repeater {
          model: [["memory", "Processor"], ["memory_alt", "Memory"]]
          Column {
            required property var modelData
            required property int index
            readonly property real v: index ? Sys.mem : Sys.cpu
            spacing: 6
            Ring { size: 78; line: 7; eased: false; value: Math.round(parent.v * 50) / 50; color: parent.v > 0.9 ? Theme.bad : parent.index ? Theme.third : Theme.accent; Txt { anchors.centerIn: parent; text: Math.round(parent.parent.v * 100); step: 6; weight: Font.Bold } }
            Txt { anchors.horizontalCenter: parent.horizontalCenter; text: parent.modelData[1]; step: -3; color: Theme.dim }
          }
        }
      }
    }
  }
  Component { id: calendar; Plate { implicitWidth: 330; implicitHeight: 336; Cal { x: 18; y: 14; width: 294; cell: 38; spacing: 2 } } }
  Component {
    id: todo
    Plate {
      implicitWidth: 300; implicitHeight: tdc.implicitHeight + 36
      Column {
        id: tdc
        x: 18; y: 18; width: 264; spacing: 4
        Txt { text: "To do"; step: 3; weight: Font.Bold; bottomPadding: 6 }
        Txt { visible: !Cfg.o.todo.length; text: "Nothing to do"; color: Theme.dim }
        Repeater {
          model: Math.min(8, Cfg.o.todo.length)
          Row {
            id: job
            required property int index
            readonly property var j: Cfg.o.todo[index] ?? ({ t: "", done: false })
            spacing: 6
            Btn { h: 32; flat: true; icon: job.j.done ? "check_circle" : "radio_button_unchecked"; ink: job.j.done ? Theme.accent : Theme.dim; onClicked: Cfg.set("todo", Cfg.o.todo.map((x, i) => i === job.index ? { t: x.t, done: !x.done } : x)) }
            Txt { height: 32; width: 220; text: job.j.t; font.strikeout: job.j.done; color: job.j.done ? Theme.dim : Theme.fg }
          }
        }
      }
    }
  }
  Component { id: notes; Plate { implicitWidth: 280; implicitHeight: Math.max(120, nt.implicitHeight + 40); color: Theme.thirdC; Txt { id: nt; x: 20; y: 20; width: 240; wrapMode: Text.Wrap; maximumLineCount: 14; verticalAlignment: Text.AlignTop; text: Cfg.o.notes || "Write in the sidebar's Notes tab"; color: Theme.thirdInk } } }
  Component {
    id: wave
    Row {
      id: wv
      readonly property bool live: Media.player?.isPlaying ?? false
      property bool counted: false
      function sync(on) { if (on !== counted) { Cava.users += on ? 1 : -1; counted = on } }
      onLiveChanged: sync(live)
      Component.onCompleted: sync(live)
      Component.onDestruction: sync(false)
      spacing: 5; height: 120
      Repeater { model: Cava.count; Rectangle { required property int index; anchors.bottom: parent.bottom; width: 9; radius: 4.5; height: 9 + 110 * (Cava.bars[index] ?? 0); color: index % 2 ? Theme.accent : Theme.primaryC } }
    }
  }
  Component {
    id: lyrics
    Column {
      id: ly
      readonly property bool live: Media.player?.isPlaying ?? false
      Component.onCompleted: Lyrics.wants++
      Component.onDestruction: Lyrics.wants--
      Timer { running: ly.live && Lyrics.lines.length > 0; interval: 400; repeat: true; onTriggered: Media.player.positionChanged() }
      width: 520; spacing: 4
      Txt { width: 520; wrapMode: Text.Wrap; text: Lyrics.lines[Lyrics.at]?.s ?? (Desk.edit ? "Lyrics show up here" : ""); font.pixelSize: 34; weight: Font.Bold; color: Theme.fg; style: Text.Outline; styleColor: Theme.tint(Theme.bg, 0.55) }
      Txt { width: 520; text: Lyrics.lines[Lyrics.at + 1]?.s ?? ""; step: 4; color: Theme.fg; opacity: 0.8; style: Text.Outline; styleColor: Theme.tint(Theme.bg, 0.4) }
    }
  }
  Component {
    id: photo
    ClippingRectangle {
      implicitWidth: 240; implicitHeight: 240; radius: 40; color: Theme.secondC
      Icon { anchors.centerIn: parent; name: "image"; size: 48; color: Theme.secondInk }
      Image { anchors.fill: parent; source: Cfg.o.desk.photo ? "file://" + Cfg.path(Cfg.o.desk.photo) : ""; asynchronous: true; fillMode: Image.PreserveAspectCrop; sourceSize.width: 720 }
    }
  }
}
