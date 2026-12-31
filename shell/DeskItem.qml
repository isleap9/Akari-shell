import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Widgets
// One widget on the wallpaper, and its handles while you arrange them.
Item {
  id: root
  required property var d
  property Item backdrop: null
  readonly property bool edit: Desk.edit
  readonly property var parts: ({ clock, weather, media, system, calendar, todo, notes, wave, lyrics, photo })
  property real sizeNow: d.s
  readonly property real viewScale: d.t === "wave" ? 1 : sizeNow
  width: Math.round((ld.item?.implicitWidth ?? 0) * viewScale); height: Math.round((ld.item?.implicitHeight ?? 0) * viewScale)
  readonly property real roomX: Math.max(1, parent.width - width)
  readonly property real roomY: Math.max(1, parent.height - height)
  x: Math.round(d.x * roomX); y: Math.round(d.y * roomY)
  Behavior on x { enabled: !mover.pressed; Move { base: 420 } }
  Behavior on y { enabled: !mover.pressed; Move { base: 420 } }
  component Plate: Rectangle { radius: 28; color: Theme.card }

  Loader { id: ld; sourceComponent: root.parts[root.d.t] ?? null; scale: root.viewScale; transformOrigin: Item.TopLeft; visible: status === Loader.Ready; onLoaded: Qt.callLater(root.soften, item) }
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
      const p = mapToItem(root.parent, e.x, e.y), cell = Cfg.o.desk.grid ? (Cfg.o.desk.gridSize || 40) : 0,
        snap = (v) => cell ? Math.round(v / cell) * cell : Math.round(v)
      root.x = Math.max(0, Math.min(root.roomX, snap(p.x - grab.x))); root.y = Math.max(0, Math.min(root.roomY, snap(p.y - grab.y)))
    }
    onReleased: { const nx = root.x / root.roomX, ny = root.y / root.roomY; root.x = Qt.binding(() => Math.round(root.d.x * root.roomX)); root.y = Qt.binding(() => Math.round(root.d.y * root.roomY)); Desk.put(root.d.id, { x: nx, y: ny }) }
  }
  Btn { visible: root.edit; h: 32; danger: true; icon: "close"; Accessible.name: "Remove"; anchors { right: parent.right; top: parent.top; margins: -20 } onClicked: Desk.drop(root.d.id) }
  Rectangle {
    visible: root.edit; width: 28; height: 28; radius: 14; color: Theme.accent; anchors { right: parent.right; bottom: parent.bottom; margins: -18 }
    Icon { anchors.centerIn: parent; name: "open_in_full"; size: 16; color: Theme.ink; rotation: 90 }
    MouseArea {
      id: rz
      anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.SizeFDiagCursor; preventStealing: true
      property point from
      property real s0: 1
      property real x0: 0
      property real y0: 0
      onPressed: (e) => { from = mapToItem(null, e.x, e.y); s0 = root.sizeNow; x0 = root.x; y0 = root.y }
      onPositionChanged: (e) => {
        if (!pressed) return
        const p = mapToItem(null, e.x, e.y), d = (p.x - from.x + p.y - from.y) / 2
        const base = Math.max(1, ld.item?.implicitWidth ?? 1)
        const wave = root.d.t === "wave"
        const maxS = wave ? 4 : Math.min(4, (root.parent.width - x0) / base, (root.parent.height - y0) / Math.max(1, ld.item?.implicitHeight ?? 1))
        root.sizeNow = Math.max(0.35, Math.min(maxS, s0 + d / base))
        if (!wave) { root.x = Math.max(0, x0); root.y = Math.max(0, y0) }
        else Desk.wavePreview = root.sizeNow
      }
      onReleased: {
        const s = Math.round(root.sizeNow * 100) / 100
        const gx = Math.max(0, Math.min(1, root.x / Math.max(1, root.parent.width - root.width)))
        const gy = Math.max(0, Math.min(1, root.y / Math.max(1, root.parent.height - root.height)))
        root.x = Qt.binding(() => Math.round(root.d.x * root.roomX))
        root.y = Qt.binding(() => Math.round(root.d.y * root.roomY))
        root.sizeNow = s
        Desk.wavePreview = 0
        Desk.put(root.d.id, { s: s, x: gx, y: gy })
      }
    }
  }
  onDChanged: sizeNow = d.s

  Component { id: clock; DeskClock { wallpaper: root.backdrop; itemScale: root.viewScale } }

  // Caelestia's dashboard weather card.
  Component {
    id: weather
    Rectangle {
      implicitWidth: 275; implicitHeight: 117; radius: 42; color: Theme.card
      Row {
        anchors.centerIn: parent; spacing: 20
        Icon { anchors.verticalCenter: parent.verticalCenter; name: Weather.ok ? Weather.icon : "cloud_off"; size: 76; color: Theme.second }
        Column {
          anchors.verticalCenter: parent.verticalCenter; spacing: 4
          Say { anchors.horizontalCenter: parent.horizontalCenter; text: Weather.ok ? Weather.now.t + Weather.unit : "--"; pt: 28; weight: Font.DemiBold; color: Theme.accent }
          Say { anchors.horizontalCenter: parent.horizontalCenter; width: Math.min(implicitWidth, 146); wrapMode: Text.WordWrap; maximumLineCount: 2; horizontalAlignment: Text.AlignHCenter; text: Weather.ok ? Weather.text : "No weather" }
        }
      }
    }
  }

  // Caelestia's dashboard media card.
  Component {
    id: media
    Rectangle {
      id: mc
      readonly property var p: Media.player
      implicitWidth: 200; implicitHeight: 408; radius: 56; color: Theme.card
      Timer { running: mc.p?.isPlaying ?? false; interval: 500; repeat: true; triggeredOnStart: true; onTriggered: mc.p.positionChanged() }
      Turn { anchors.centerIn: art; size: 172; line: 6; from: -180; sweep: 180; wavy: true; moving: mc.p?.isPlaying ?? false; value: (mc.p?.position ?? 0) / Math.max(1, mc.p?.length ?? 1) }
      FrameCover { id: art; x: 34; y: 34; width: 132; height: 132 }
      Column {
        id: words; y: 178; width: parent.width; spacing: 8
        Say { x: 16; width: 168; horizontalAlignment: Text.AlignHCenter; text: mc.p ? mc.p.trackTitle || "Unknown title" : "No media"; pt: 14; weight: Font.Medium; color: Theme.accent }
        Say { x: 16; width: 168; horizontalAlignment: Text.AlignHCenter; text: mc.p ? mc.p.trackAlbum || "Unknown album" : "No media"; color: Theme.line }
        Say { x: 16; width: 168; horizontalAlignment: Text.AlignHCenter; text: mc.p ? mc.p.trackArtist || "Unknown artist" : "No media"; color: Theme.second }
        Item { width: 1; height: 4 }
        FramePlay { x: 16; width: 168 }
      }
      AnimatedImage {
        id: cat
        x: 32; y: words.y + words.height + 8; width: 136; height: parent.height - y - 16; source: Qt.resolvedUrl("art/bongocat.gif"); asynchronous: true
        playing: (mc.p?.isPlaying ?? false) && Cfg.o.motion.speed > 0; speed: 0.4; fillMode: Image.PreserveAspectFit
      }
    }
  }

  // Caelestia's dashboard resources card.
  Component {
    id: system
    Rectangle {
      id: res
      readonly property real ring: (height - 56) / 3
      implicitWidth: Math.round(ring + 32); implicitHeight: 279; radius: 16; color: Theme.card
      Component.onCompleted: Perf.users++
      Component.onDestruction: Perf.users--
      Column {
        x: 16; y: 16; spacing: 12
        Repeater {
          model: [["memory", Theme.accent, Perf.num("cpu") / 100], ["memory_alt", Theme.third, Perf.num("mem") / Math.max(1, Perf.num("memt"))], ["hard_disk", Theme.second, Perf.num("disk") / Math.max(1, Perf.num("diskt"))]]
          Turn { required property var modelData; size: res.ring; line: 6; value: modelData[2]; color: modelData[1]; Icon { anchors.centerIn: parent; name: parent.modelData[0]; size: 32; color: parent.modelData[1] } }
        }
      }
    }
  }

  // Caelestia's dashboard calendar card.
  Component {
    id: calendar
    Rectangle {
      id: cal
      implicitWidth: 387; implicitHeight: 279; radius: 28; color: Theme.card; clip: true
      property int off: 0
      property int shown: 0
      SystemClock { id: calClock; precision: SystemClock.Hours }
      readonly property date first: new Date(calClock.date.getFullYear(), calClock.date.getMonth() + shown, 1)
      readonly property int lead: (first.getDay() - Cfg.o.date.first + 7) % 7
      readonly property int spot: off || shown ? -1 : lead + calClock.date.getDate() - 1
      readonly property real cw: (width - 32) / 7
      onOffChanged: flip.restart()
      SequentialAnimation {
        id: flip
        readonly property int dir: cal.off > cal.shown ? 1 : -1
        property int d: 1
        ScriptAction { script: flip.d = flip.dir }
        ParallelAnimation { NumberAnimation { target: days; property: "opacity"; to: 0; duration: Theme.ms(130) } NumberAnimation { target: days; property: "x"; to: 16 - 28 * flip.d; duration: Theme.ms(130) } }
        ScriptAction { script: { cal.shown = cal.off; days.x = 16 + 28 * flip.d } }
        ParallelAnimation { NumberAnimation { target: days; property: "opacity"; to: 1; duration: Theme.ms(200) } Move { target: days; property: "x"; to: 16; base: 380 } }
      }
      MouseArea { anchors.fill: parent; acceptedButtons: Qt.MiddleButton; onWheel: (e) => cal.off += e.angleDelta.y > 0 ? -1 : 1; onClicked: cal.off = 0 }
      RowLayout {
        x: 16; y: 16; width: parent.width - 32; height: 36; spacing: 4
        Pad { tone: "text"; icon: "chevron_left"; size: 20; onClicked: cal.off-- }
        Rectangle {
          Layout.fillWidth: true; implicitHeight: 32; radius: 16; color: "transparent"
          Ripple { visible: cal.off !== 0; area: mm; ink: Theme.accent }
          Say { anchors.centerIn: parent; text: Qt.formatDate(cal.first, "MMMM yyyy"); pt: 14; weight: Font.Medium; color: Theme.accent; opacity: days.opacity }
          MouseArea { id: mm; anchors.fill: parent; hoverEnabled: true; enabled: cal.off !== 0; cursorShape: Qt.PointingHandCursor; onClicked: cal.off = 0 }
        }
        Pad { tone: "text"; icon: "chevron_right"; size: 20; onClicked: cal.off++ }
      }
      Row { x: 16; y: 56; Repeater { model: 7; Say { required property int index; readonly property int d: (index + Cfg.o.date.first) % 7; width: cal.cw; height: 20; horizontalAlignment: Text.AlignHCenter; text: Qt.formatDate(new Date(2023, 0, 1 + d), "ddd"); weight: Font.Medium; color: d % 6 ? Theme.fg : Theme.third } } }
      Item {
        id: days
        x: 16; y: 80; width: parent.width - 32; height: 186
        Form { visible: cal.spot >= 0; size: 36; kind: "sunny"; color: Theme.accent; x: cal.cw * (cal.spot % 7 + 0.5) - 18; y: Math.floor(cal.spot / 7) * 31 - 4 }
        Repeater {
          model: 42
          Item {
            id: day
            required property int index
            readonly property date d: new Date(cal.first.getFullYear(), cal.first.getMonth(), 1 - cal.lead + index)
            readonly property bool here: index === cal.spot
            x: cal.cw * (index % 7); y: Math.floor(index / 7) * 31; width: cal.cw; height: 28
            Say { anchors.centerIn: parent; horizontalAlignment: Text.AlignHCenter; text: day.d.getDate(); color: day.here ? Theme.ink : day.d.getDay() % 6 ? Theme.dim : Theme.third; opacity: day.d.getMonth() === cal.first.getMonth() ? 1 : 0.4 }
          }
        }
      }
    }
  }

  Component {
    id: todo
    Plate {
      implicitWidth: 300; implicitHeight: tdc.implicitHeight + 32
      Column {
        id: tdc
        x: 16; y: 16; width: 268; spacing: 4
        Say { text: "To do"; pt: 16; weight: Font.Medium; color: Theme.fg; bottomPadding: 4 }
        Say { visible: !Cfg.o.todo.length; text: "Nothing to do"; color: Theme.dim }
        Repeater {
          model: Math.min(8, Cfg.o.todo.length)
          Item {
            id: job
            required property int index
            readonly property var j: Cfg.o.todo[index] ?? ({ t: "", done: false })
            width: 268; height: 32
            Icon { anchors.verticalCenter: parent.verticalCenter; name: job.j.done ? "check_circle" : "radio_button_unchecked"; on: job.j.done; size: 20; color: job.j.done ? Theme.accent : Theme.dim }
            Say { anchors { left: parent.left; leftMargin: 32; right: parent.right; verticalCenter: parent.verticalCenter } text: job.j.t; pt: 14; font.strikeout: job.j.done; color: job.j.done ? Theme.dim : Theme.fg }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Cfg.set("todo", Cfg.o.todo.map((x, i) => i === job.index ? { t: x.t, done: !x.done } : x)) }
          }
        }
      }
    }
  }

  Component {
    id: notes
    Plate {
      implicitWidth: 280; implicitHeight: Math.max(120, nt.implicitHeight + 32)
      Say { id: nt; x: 16; y: 16; width: 248; wrapMode: Text.Wrap; maximumLineCount: 14; verticalAlignment: Text.AlignTop; text: Cfg.o.notes || "Write in the sidebar's Notes tab"; pt: 14; color: Cfg.o.notes ? Theme.fg : Theme.dim }
    }
  }

  // The visualiser itself fills the bottom of the wallpaper, under the frame, like Caelestia's. Here it is only a handle while arranging.
  Component {
    id: wave
    Item {
      visible: root.edit
      implicitWidth: root.edit ? 220 : 0
      implicitHeight: root.edit ? 76 : 0
      Rectangle {
        anchors.fill: parent; radius: 28; color: Theme.card
        Row {
          anchors.centerIn: parent; spacing: 12
          Icon { anchors.verticalCenter: parent.verticalCenter; name: "graphic_eq"; on: true; size: 24; color: Theme.accent }
          Column {
            anchors.verticalCenter: parent.verticalCenter; spacing: 2
            Say { text: "Visualiser"; pt: 14; weight: Font.Medium }
            Say { text: "Full width, bars at " + Math.round(root.sizeNow / 2.8 * 100) + "% height"; pt: 11; color: Theme.dim }
          }
        }
      }
    }
  }

  // Caelestia's synced lyrics, in the same list style as the media tab.
  Component {
    id: lyrics
    Item {
      id: ly
      readonly property bool live: Media.player?.isPlaying ?? false
      Component.onCompleted: Lyrics.wants++
      Component.onDestruction: Lyrics.wants--
      Timer { running: ly.live && Lyrics.lines.length > 0; interval: 250; repeat: true; onTriggered: Media.player.positionChanged() }
      implicitWidth: 520; implicitHeight: 220
      Say { visible: Lyrics.lines.length === 0 && Desk.edit; anchors.centerIn: parent; text: "Lyrics show up here"; pt: 14; color: Theme.line }
      ListView {
        id: verse
        anchors.fill: parent
        clip: true; spacing: 8; model: Lyrics.lines
        function follow() {
          if (moving || Lyrics.at < 0 || Lyrics.lines.length === 0) return
          glide.stop()
          const was = contentY
          positionViewAtIndex(Lyrics.at, ListView.Center)
          glide.to = contentY
          contentY = was
          glide.start()
        }
        onCountChanged: Qt.callLater(follow)
        NumberAnimation { id: glide; target: verse; property: "contentY"; duration: Theme.ms(600); easing.type: Easing.OutCubic }
        Connections { target: Lyrics; function onAtChanged() { verse.follow() } }
        delegate: Say {
          id: line
          required property var modelData
          required property int index
          readonly property bool here: index === Lyrics.at
          readonly property real at: y - verse.contentY + height / 2
          width: ListView.view.width; text: modelData.s || ". . ."; wrapMode: Text.Wrap; pt: 14
          color: here ? Theme.accent : lh.hovered ? Theme.fg : Theme.line
          opacity: Math.max(0, Math.min(1, Math.min(at, verse.height - at) / 30))
          layer.enabled: here
          layer.effect: MultiEffect { shadowEnabled: true; shadowColor: Theme.accent; shadowOpacity: 0.5; shadowBlur: 0.6; blur: 0.4 }
          Behavior on color { ColorAnimation { duration: Theme.ms(300) } }
          HoverHandler { id: lh; cursorShape: Qt.PointingHandCursor }
          TapHandler { enabled: Media.player?.canSeek ?? false; onTapped: Media.player.position = line.modelData.t }
        }
      }
    }
  }

  Component {
    id: photo
    ClippingRectangle {
      implicitWidth: 240; implicitHeight: 240; radius: 48; color: Theme.card
      Icon { anchors.centerIn: parent; name: "image"; size: 48; color: Theme.dim }
      Image { anchors.fill: parent; source: Cfg.o.desk.photo ? "file://" + Cfg.path(Cfg.o.desk.photo) : ""; asynchronous: true; fillMode: Image.PreserveAspectCrop; sourceSize.width: 720 }
    }
  }
}
