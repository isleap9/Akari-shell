import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import qs.core
import qs.services
import qs.ui

// The wallpaper switcher, like Caelestia's: a carousel of pictures and videos.
// Arrows, the wheel or a drag preview live, Enter or a click keeps it, Esc puts the old one back.
Item {
  id: root
  required property var bar
  readonly property var files: Walls.files
  // Only the cards around the current place exist. Each keeps its picture while the row moves: a step gives
  // one card at the far end the next picture, out of sight, and the others stay as they are.
  readonly property int cards: 7
  readonly property int firstCard: Math.round(pos) - 3
  readonly property real maxW: Math.max(320, bar.width - bar.inset("left") - bar.inset("right") - 48)
  readonly property real maxH: Math.max(280, bar.height - bar.inset("top") - bar.inset("bottom") - 48)
  implicitWidth: Math.min(1160, maxW)
  implicitHeight: Math.min(590, maxH)
  width: implicitWidth
  height: implicitHeight

  readonly property real edge: 28
  readonly property int headH: 44
  readonly property int footH: 48
  readonly property real stageW: Math.max(0, width - edge * 2)
  readonly property real stageH: Math.max(0, height - edge * 2 - headH - footH - 16)
  readonly property real cardW: Math.max(120, Math.min(stageW * 0.5, Math.max(0, stageH - 30) * 16 / 9))
  readonly property real cardH: cardW * 9 / 16
  readonly property real step: cardW * 0.92

  property var origin: null          // what was on before, for Esc
  property string target: ""         // the screen it is for, or all of them
  property string wantPath: ""       // a Wallhaven download to show once the folder scan finds it
  property string mode: "local"      // local carousel or Wallhaven search
  property string havenFail: ""
  property bool havenFilters: false
  readonly property bool haven: mode === "wallhaven"
  property int index: 0
  property real pos: 0
  property bool moved: false
  property bool settled: false
  property bool pressed: false
  property bool dragging: false
  property real dragFrom: 0
  property real dragStart: 0
  property int dragStartIndex: 0
  property real dragVel: 0
  property real dragLastX: 0
  property real dragLastT: 0
  property real wheelSum: 0
  readonly property real snapAt: 0.3         // drag this share of a card to switch
  readonly property real flickSpeed: 420     // px/s: a quick flick is enough on its own

  focus: true
  Component.onCompleted: {
    origin = Walls.worn()
    if (Walls.split) target = bar.screen?.name ?? ""
    locate()
    Walls.scan()
    forceActiveFocus()
    Qt.callLater(() => { if (!settled) forceActiveFocus() })
  }
  onFilesChanged: if (wantPath || (!moved && !settled)) locate()
  function locate() {
    const at = files.indexOf(wantPath || Walls.of(target || Sys.mainScreen))
    if (at >= 0) {
      index = at
      pos = at
      if (wantPath) wantPath = ""
    } else if (!wantPath) {
      index = 0
      pos = 0
    }
  }

  function previewAt(i) {
    if (settled || !files.length) return
    const p = files[Math.max(0, Math.min(files.length - 1, i))]
    Walls.put(p, target)
  }
  // What the screen before got stays, so one visit can set them all. Esc puts everything back.
  function aim(name) {
    if (name === target || pressed) return
    if (rest.running) { rest.stop(); previewAt(index) }
    snap.stop()
    target = name
    locate()
  }
  Connections { target: Quickshell; function onScreensChanged() { if (!Quickshell.screens.some((s) => s.name === root.target)) root.target = "" } }
  // Only once it rests: each preview reads a whole picture and recolours the shell.
  function preview() { rest.restart() }
  Timer { id: rest; interval: 400; onTriggered: root.previewAt(root.index) }
  function snapTo() {
    if (pos === index) return
    snap.to = index
    snap.restart()
  }
  function stepBy(d) {
    if (pressed || !files.length) return
    const i = index + d
    if (i < 0 || i >= files.length || i === index) return
    moved = true
    index = i
    preview()
    snapTo()
  }
  function jump(i) {
    if (!files.length || i < 0 || i >= files.length || i === index) return
    snap.stop()
    moved = true
    index = i
    pos = i
    preview()
  }
  function random() {
    if (files.length < 2) return
    let i = index
    while (i === index) i = Math.floor(Math.random() * files.length)
    jump(i)
  }
  function wheelBy(e) {
    if (pressed) return
    const d = Math.abs(e.angleDelta.y) >= Math.abs(e.angleDelta.x) ? e.angleDelta.y : -e.angleDelta.x
    if (!d) return
    wheelSum += d
    wheelRestart.restart()
    if (Math.abs(wheelSum) >= 60) {
      const dir = wheelSum > 0 ? -1 : 1
      wheelSum = 0
      stepBy(dir)
    }
  }
  function pick(i) {
    if (!files.length) return
    const p = files[i]
    settled = true
    rest.stop()
    Walls.put(p, target)
    bar.close()
  }
  function commit() {
    if (!files.length) return
    pick(index)
  }
  function revert() {
    if (settled) return
    settled = true
    if (origin?.path) Walls.wear(origin)
  }
  function cancel() {
    snap.stop()
    revert()
    bar.close()
  }
  function openSettings() {
    revert()
    bar.close()
    Sys.sh("qs -c akari ipc call shell page wallpapers")
  }
  function openFolder() {
    revert()
    bar.close()
    Sys.sh("xdg-open " + Sys.q(Walls.dir))
  }

  // ---- Wallhaven ----
  function openHaven() {
    if (mode === "wallhaven") return
    havenFail = ""
    havenFilters = false
    mode = "wallhaven"
    if (!Wallhaven.count && !Wallhaven.loading) Wallhaven.search(Wallhaven.query)
    Qt.callLater(() => search.input.forceActiveFocus())
  }
  function closeHaven() {
    if (mode !== "wallhaven") return
    if (Wallhaven.savingId) Wallhaven.detach()
    mode = "local"
    havenFilters = false
    havenFail = ""
    Qt.callLater(() => root.forceActiveFocus())
  }
  function runSearch() {
    havenFail = ""
    havenFilters = false
    hv.currentIndex = -1
    hv.contentY = 0
    Wallhaven.search(search.input.text)
  }
  function useHaven(it) {
    if (!it || Wallhaven.savingId) return
    havenFail = ""
    Wallhaven.download(it, (path) => {
      wantPath = path
      moved = true
      havenFilters = false
      mode = "local"
      Walls.put(path, target)
      Walls.scan()
      Qt.callLater(() => root.forceActiveFocus())
    }, (msg) => { havenFail = msg })
  }

  // Drag the carousel left or right. `pos` is the floating place between wallpapers, so the whole
  // row follows the pointer and springs to the chosen one when the button is let go.
  function dragBegin(x) {
    if (!files.length) return
    snap.stop()
    pressed = true
    dragging = false
    dragFrom = x
    dragStart = pos
    dragStartIndex = index
    dragVel = 0
    dragLastX = x
    dragLastT = Date.now()
  }
  function dragTo(x) {
    if (!pressed || !files.length) return
    const dx = x - dragFrom
    if (!dragging && Math.abs(dx) > 8) dragging = true
    if (!dragging) return
    const now = Date.now(), dt = now - dragLastT
    if (dt > 0) {
      dragVel = dragVel * 0.35 + ((x - dragLastX) / dt * 1000) * 0.65
      dragLastX = x
      dragLastT = now
    }
    const last = files.length - 1
    let p = dragStart - dx / step
    if (p < 0) p *= 0.25
    else if (p > last) p = last + (p - last) * 0.25
    pos = p
    const y = p - dragStart
    const steps = y >= 0 ? Math.floor(y + (1 - snapAt) + 0.000001) : -Math.floor(-y + (1 - snapAt) + 0.000001)
    const near = Math.max(0, Math.min(last, dragStartIndex + steps))
    if (near !== index) {
      moved = true
      index = near
      preview()
    }
  }
  function dragEnd(clickIndex) {
    if (!pressed) return
    pressed = false
    if (!dragging) {
      if (clickIndex >= 0) pick(clickIndex)
      else snapTo()
      return
    }
    dragging = false
    const last = files.length - 1
    const vel = Date.now() - dragLastT > 120 ? 0 : dragVel
    const dir = vel < -flickSpeed ? 1 : vel > flickSpeed ? -1 : 0      // left flick goes forward
    if (dir !== 0 && index === dragStartIndex) {
      const to = Math.max(0, Math.min(last, dragStartIndex + dir))
      if (to !== index) {
        moved = true
        index = to
        preview()
      }
    }
    snapTo()
  }
  function dragCancel() {
    if (!pressed) return
    pressed = false
    dragging = false
    snapTo()
  }
  Timer { id: wheelRestart; interval: 260; onTriggered: root.wheelSum = 0 }
  Move { id: snap; target: root; property: "pos"; base: 440 }

  Component.onDestruction: { Wallhaven.detach(); revert() }
  Connections {
    target: root.bar
    function onPanelChanged() { if (root.bar.panel !== "wallpapers") root.revert() }
    function onKeysChanged() {
      if (root.bar.panel === "wallpapers" && root.bar.keys !== 0 && !root.settled && root.mode === "local") {
        if (!root.activeFocus) root.forceActiveFocus()
      }
    }
  }

  Keys.onPressed: (e) => {
    if (root.mode === "wallhaven") {
      if (e.key === Qt.Key_Escape) {
        if (root.havenFilters) { root.havenFilters = false; Qt.callLater(() => root.forceActiveFocus()) }
        else root.closeHaven()
        e.accepted = true
      }
      return
    }
    if (!root.files.length && e.key !== Qt.Key_Escape) return
    switch (e.key) {
      case Qt.Key_Left: case Qt.Key_Up: root.stepBy(-1); e.accepted = true; break
      case Qt.Key_Right: case Qt.Key_Down: root.stepBy(1); e.accepted = true; break
      case Qt.Key_Tab: if (Walls.many) { const all = [""].concat(Quickshell.screens.map((s) => s.name)); root.aim(all[(all.indexOf(root.target) + 1) % all.length]); e.accepted = true } break
      case Qt.Key_Home: root.jump(0); e.accepted = true; break
      case Qt.Key_End: root.jump(root.files.length - 1); e.accepted = true; break
      case Qt.Key_Return: case Qt.Key_Enter: case Qt.Key_Space: root.commit(); e.accepted = true; break
      case Qt.Key_Escape: root.cancel(); e.accepted = true; break
    }
  }

  // ---- header ----
  Item {
    id: head
    anchors { left: parent.left; right: parent.right; top: parent.top; leftMargin: root.edge; rightMargin: root.edge; topMargin: root.edge - 2 }
    height: root.headH
    Rectangle {
      id: badge
      anchors.verticalCenter: parent.verticalCenter
      width: 38; height: 38; radius: 14; color: Theme.secondC
      Icon { anchors.centerIn: parent; name: root.haven ? "search" : "wallpaper"; on: true; size: 22; color: Theme.secondInk }
    }
    Column {
      anchors { left: badge.right; leftMargin: 12; verticalCenter: parent.verticalCenter }
      spacing: 1
      Say { text: root.haven ? "Wallhaven" : "Wallpapers"; pt: 17; weight: Font.Bold }
      Say {
        text: root.haven ? "Pictures and filters from wallhaven.cc"
          : root.files.length ? "Preview as you go, then keep one" : "Your pictures and videos on the desktop"
        pt: 11; color: Theme.dim
      }
    }
    Row {
      visible: Walls.many
      anchors { right: countBox.visible ? countBox.left : parent.right; rightMargin: countBox.visible ? 12 : 0; verticalCenter: parent.verticalCenter }
      spacing: 6
      Repeater {
        model: Walls.many ? [""].concat(Quickshell.screens.map((s) => s.name)) : []
        Btn {
          required property string modelData
          h: 34; on: root.target === modelData
          icon: modelData ? "desktop_windows" : "select_all"; text: modelData || "All screens"
          Accessible.name: modelData ? "Wallpaper of " + modelData : "Wallpaper of all screens"
          onClicked: { root.aim(modelData); if (!root.haven) root.forceActiveFocus() }
        }
      }
    }
    Rectangle {
      id: countBox
      visible: root.haven ? Wallhaven.count > 0 : root.files.length > 0
      anchors { right: parent.right; verticalCenter: parent.verticalCenter }
      width: countText.implicitWidth + 24; height: 34; radius: 17; color: Theme.card
      Say {
        id: countText; anchors.centerIn: parent
        text: root.haven ? (Wallhaven.total ? Wallhaven.total + " results" : String(Wallhaven.count)) : (root.index + 1) + " / " + root.files.length
        pt: 12; weight: Font.Medium; color: Theme.fg
      }
    }
  }

  // ---- carousel ----
  Item {
    id: stage
    anchors { left: parent.left; right: parent.right; top: head.bottom; bottom: foot.top; leftMargin: root.edge; rightMargin: root.edge; topMargin: 10; bottomMargin: 2 }
    clip: true

    MouseArea {
      anchors.fill: parent
      z: -1
      visible: !root.haven
      cursorShape: root.dragging ? Qt.ClosedHandCursor : Qt.ArrowCursor
      onPressed: (e) => root.dragBegin(mapToItem(null, e.x, e.y).x)
      onPositionChanged: (e) => { if (pressed) root.dragTo(mapToItem(null, e.x, e.y).x) }
      onReleased: root.dragEnd(-1)
      onCanceled: root.dragCancel()
      onWheel: (e) => { root.wheelBy(e); e.accepted = true }
    }

    Repeater {
      model: root.cards
      Item {
        id: card
        required property int index
        readonly property int at: root.firstCard + ((index - root.firstCard) % root.cards + root.cards) % root.cards
        readonly property string path: root.files[at] ?? ""
        readonly property real offset: at - root.pos
        readonly property real dist: Math.abs(offset)
        readonly property bool near: dist < 2 && !root.haven && !!path
        readonly property bool here: at === root.index && !root.haven
        readonly property bool hovered: cardMa.containsMouse
        width: root.cardW; height: root.cardH + 30
        x: stage.width / 2 + offset * root.step - width / 2
        y: (stage.height - height) / 2
        visible: near
        opacity: dist <= 1 ? 1 - 0.38 * dist : 0.62 * Math.max(0, 1 - (dist - 1))
        scale: dist <= 1 ? 1 - 0.32 * dist : 0.68 - 0.16 * Math.min(1, dist - 1)
        z: dist < 0.5 ? 3 : dist < 1.5 ? 2 : 1

        ClippingRectangle {
          id: face
          anchors { top: parent.top; horizontalCenter: parent.horizontalCenter }
          width: root.cardW; height: root.cardH
          radius: Math.max(0, Math.min(26, Theme.radius))
          color: Theme.card

          Loader {
            id: thumb
            anchors.fill: parent
            active: !!card.path
            sourceComponent: thumbComp
            onLoaded: {
              item.path = Qt.binding(() => card.path)
              item.active = true      // also the ones just out of sight, so they are ready when they come in
              item.wantW = Qt.binding(() => root.cardW)
            }
          }
        }
        Rectangle {
          anchors.fill: face
          radius: face.radius
          color: "transparent"
          border.width: card.here ? 3 : card.hovered ? 2 : 0
          border.color: card.here ? Theme.accent : Theme.tint(Theme.fg, 0.45)
          Behavior on border.width { NumberAnimation { duration: Theme.ms(140) } }
        }
        Say {
          anchors { top: face.bottom; topMargin: 9; left: parent.left; right: parent.right; leftMargin: 10; rightMargin: 10 }
          horizontalAlignment: Text.AlignHCenter
          elide: Text.ElideMiddle
          text: card.path.split("/").pop()
          pt: 11
          weight: card.here ? Font.Medium : Font.Normal
          color: card.here ? Theme.fg : Theme.dim
        }
        MouseArea {
          id: cardMa
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: root.dragging ? Qt.ClosedHandCursor : Qt.PointingHandCursor
          onPressed: (e) => root.dragBegin(mapToItem(null, e.x, e.y).x)
          onPositionChanged: (e) => { if (pressed) root.dragTo(mapToItem(null, e.x, e.y).x) }
          onReleased: root.dragEnd(card.at)
          onCanceled: root.dragCancel()
          onWheel: (e) => { root.wheelBy(e); e.accepted = true }
        }
      }
    }

    // No pictures in the folder yet.
    Column {
      visible: root.files.length === 0 && !root.haven
      anchors.centerIn: parent
      spacing: 10
      Icon { anchors.horizontalCenter: parent.horizontalCenter; name: "hide_image"; size: 52; color: Theme.dim }
      Say { anchors.horizontalCenter: parent.horizontalCenter; text: "No wallpapers yet"; pt: 16; weight: Font.Medium }
      Say { width: Math.min(stage.width - 32, 420); horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; text: "Put pictures or videos in " + Cfg.o.wall.dir; pt: 11; color: Theme.dim }
      Row {
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 8; topPadding: 6
        Btn { h: 40; on: true; icon: "folder_open"; text: "Open folder"; onClicked: root.openFolder() }
        Btn { h: 40; icon: "tune"; text: "Settings"; onClicked: root.openSettings() }
      }
    }

    // ---- Wallhaven search ----
    Item {
      id: havenView
      anchors.fill: parent
      visible: root.haven

      RowLayout {
        id: searchBar
        anchors { left: parent.left; right: parent.right; top: parent.top }
        height: 40
        spacing: 8
        Field {
          id: search
          Layout.fillWidth: true
          implicitHeight: 40
          icon: "search"
          hint: "Search Wallhaven: tag, @user, id:123, type:png, like:ID"
          Component.onCompleted: if (Wallhaven.query) input.text = Wallhaven.query
          input.Keys.onReturnPressed: (e) => { root.runSearch(); e.accepted = true }
          input.Keys.onEscapePressed: (e) => { if (root.havenFilters) root.havenFilters = false; else root.closeHaven(); e.accepted = true }
        }
        Btn { h: 40; on: true; text: "Search"; onClicked: root.runSearch() }
        Btn {
          h: 40
          icon: root.havenFilters ? "grid_view" : "tune"
          text: root.havenFilters ? "Results" : "Filters" + (Wallhaven.filterCount ? " (" + Wallhaven.filterCount + ")" : "")
          on: root.havenFilters || Wallhaven.filterCount > 0
          Accessible.name: root.havenFilters ? "Show Wallhaven results" : "Wallhaven filters"
          onClicked: { if (root.havenFilters) root.runSearch(); else root.havenFilters = true }
        }
      }

      WallFilters {
        visible: root.havenFilters
        enabled: visible
        anchors { left: parent.left; right: parent.right; top: searchBar.bottom; bottom: parent.bottom; topMargin: 10 }
        onApplied: root.runSearch()
      }

      GridView {
        id: hv
        anchors { left: parent.left; right: parent.right; top: searchBar.bottom; bottom: parent.bottom; topMargin: 12 }
        readonly property int cols: Math.max(1, Math.floor(width / 230))
        cellWidth: width / Math.max(1, cols)
        cellHeight: Math.ceil((cellWidth - 10) * 9 / 16) + 30
        visible: !root.havenFilters && count > 0
        clip: true
        model: Wallhaven.items
        boundsBehavior: Flickable.StopAtBounds
        activeFocusOnTab: true
        currentIndex: -1
        onActiveFocusChanged: if (activeFocus && currentIndex < 0 && count > 0) currentIndex = 0
        onCountChanged: if (activeFocus && currentIndex < 0 && count > 0) currentIndex = 0
        onContentYChanged: {
          if (!Wallhaven.loading && !Wallhaven.error && Wallhaven.page < Wallhaven.lastPage && contentHeight > height && contentY + height > contentHeight - 180) Wallhaven.more()
        }
        Keys.onReturnPressed: (e) => { root.useHaven(Wallhaven.itemAt(currentIndex)); e.accepted = true }
        Keys.onEnterPressed: (e) => { root.useHaven(Wallhaven.itemAt(currentIndex)); e.accepted = true }
        Keys.onSpacePressed: (e) => { root.useHaven(Wallhaven.itemAt(currentIndex)); e.accepted = true }
        Keys.onEscapePressed: (e) => { root.closeHaven(); e.accepted = true }

        delegate: Item {
          id: wc
          required property string wid
          required property string thumb
          required property string resolution
          required property int index
          readonly property bool busy: Wallhaven.savingId === wid
          readonly property bool here: hv.activeFocus && hv.currentIndex === index
          readonly property bool hovered: havenMa.containsMouse
          width: hv.cellWidth; height: hv.cellHeight

          ClippingRectangle {
            id: wface
            x: 5; y: 4
            width: parent.width - 10
            height: width * 9 / 16
            radius: wc.hovered && !wc.busy ? Math.min(20, Theme.radius) : Math.min(14, Theme.radius)
            color: Theme.card
            Behavior on radius { Ease {} }
            Image {
              id: wpic
              anchors.fill: parent
              source: wc.thumb
              asynchronous: true
              cache: true
              smooth: true
              sourceSize.width: Math.round(Math.max(160, wface.width) * 1.5)
              sourceSize.height: Math.round(Math.max(90, wface.height) * 1.5)
              fillMode: Image.PreserveAspectCrop
              opacity: status === Image.Ready ? 1 : 0
              Behavior on opacity { NumberAnimation { duration: Theme.ms(180) } }
            }
            Icon { anchors.centerIn: parent; visible: wpic.status !== Image.Ready; name: "image"; on: true; size: 34; color: Theme.dim }
            Rectangle {
              anchors.fill: parent
              color: Theme.fg
              opacity: wc.hovered && !wc.busy ? 0.12 : 0
              Behavior on opacity { NumberAnimation { duration: Theme.ms(140) } }
            }
            Rectangle {
              visible: wc.busy
              anchors.fill: parent
              color: Theme.tint(Theme.bg, 0.72)
              Column {
                anchors.centerIn: parent
                spacing: 6
                Icon { anchors.horizontalCenter: parent.horizontalCenter; name: "download"; on: true; size: 26; color: Theme.fg }
                Say { anchors.horizontalCenter: parent.horizontalCenter; text: "Downloading..."; pt: 10; weight: Font.Medium; color: Theme.fg }
              }
            }
          }
          Rectangle {
            anchors.fill: wface
            radius: wface.radius
            color: "transparent"
            border.width: wc.here ? 2 : 0
            border.color: Theme.accent
            z: 2
          }
          Say {
            anchors { top: wface.bottom; topMargin: 5; left: wface.left; right: wface.right }
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            text: String(wc.resolution || "").replace("x", " × ")
            pt: 10
            color: wc.hovered || wc.here ? Theme.fg : Theme.dim
          }
          MouseArea {
            id: havenMa
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            enabled: !Wallhaven.savingId
            onPressed: { hv.forceActiveFocus(); hv.currentIndex = wc.index }
            onClicked: root.useHaven(Wallhaven.itemAt(wc.index))
          }
        }
      }

      Item {
        anchors { left: parent.left; right: parent.right; top: searchBar.bottom; bottom: parent.bottom; topMargin: 12 }
        visible: !root.havenFilters && hv.count === 0
        Column {
          anchors.centerIn: parent
          width: Math.min(parent.width - 32, 440)
          spacing: 10
          Icon {
            anchors.horizontalCenter: parent.horizontalCenter
            name: Wallhaven.error || root.havenFail ? "cloud_off" : Wallhaven.loading ? "hourglass_empty" : "hide_image"
            on: true
            size: 48
            color: Wallhaven.error || root.havenFail ? Theme.bad : Theme.dim
          }
          Say {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            text: Wallhaven.loading ? "Searching Wallhaven..."
              : Wallhaven.error ? Wallhaven.error
              : root.havenFail ? root.havenFail
              : Wallhaven.query ? "No wallpapers for \"" + Wallhaven.query + "\""
              : "No wallpapers to show"
            pt: 15
            weight: Font.Medium
            color: Wallhaven.error || root.havenFail ? Theme.bad : Theme.fg
          }
          Say {
            visible: !Wallhaven.loading && !Wallhaven.error && !root.havenFail && !!Wallhaven.query
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            text: "Try a different search"
            pt: 11
            color: Theme.dim
          }
          Btn {
            visible: !!Wallhaven.error
            anchors.horizontalCenter: parent.horizontalCenter
            h: 38
            icon: "refresh"
            text: "Try again"
            onClicked: root.runSearch()
          }
        }
      }
    }
  }

  // ---- footer ----
  Item {
    id: foot
    anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: root.edge; rightMargin: root.edge; bottomMargin: root.edge - 6 }
    height: root.footH
    RowLayout {
      anchors.fill: parent
      spacing: 10
      Say {
        Layout.fillWidth: true
        elide: Text.ElideRight
        text: root.haven
          ? (root.havenFilters ? "Choose any Wallhaven filter, then Apply filters"
            : root.havenFail ? root.havenFail
            : Wallhaven.savingId ? "Downloading..."
            : Wallhaven.loading ? (Wallhaven.count ? "Loading more..." : "Searching Wallhaven...")
            : Wallhaven.error ? Wallhaven.error
            : Wallhaven.count ? (Wallhaven.page < Wallhaven.lastPage ? "Scroll for more · click a picture to use it" : "Click a picture to use it")
            : Wallhaven.query ? "No wallpapers for " + Wallhaven.query
            : "Wallpapers from wallhaven.cc")
          : (root.files.length ? "← →, scroll or drag to browse · " + (Walls.many ? "Tab for the next screen · " : "") + "Enter to use · Esc to cancel" : Cfg.o.wall.dir)
        pt: 11
        color: root.haven && (root.havenFail || Wallhaven.error) ? Theme.bad : Theme.dim
      }
      Btn { visible: !root.haven && root.files.length > 1; h: 38; icon: "shuffle"; text: "Random"; Accessible.name: "Random wallpaper"; onClicked: root.random() }
      Btn { visible: !root.haven; h: 38; icon: "search"; text: "Wallhaven"; Accessible.name: "Search Wallhaven"; onClicked: root.openHaven() }
      Btn { visible: !root.haven; h: 38; icon: "tune"; Accessible.name: "Wallpaper settings"; onClicked: root.openSettings() }
      Btn { visible: root.haven; h: 38; icon: "photo_library"; text: "Library"; Accessible.name: "Back to your wallpapers"; onClicked: root.closeHaven() }
    }
  }

  Component {
    id: thumbComp
    Item {
      id: th
      property string path: ""
      property bool active: false
      property real wantW: 500
      readonly property bool video: Walls.isVideo(path)
      readonly property string framePath: video ? Walls.thumb(path) : path
      readonly property bool show: active && !!path && (!video || ready)
      property bool ready: false

      function ensure() {
        if (active && Walls.isVideo(path) && !ready && !grab.running) { grab.of = path; grab.running = true }
      }
      onActiveChanged: ensure()
      onPathChanged: { ready = false; ensure() }
      Component.onCompleted: ensure()

      Process {
        id: grab
        property string of: ""      // the card may have got another video meanwhile
        command: ["sh", "-c", "[ -s \"$2\" ] || { mkdir -p \"$(dirname \"$2\")\"; t=\"$2.$$.tmp\"; ffmpeg -v error -y -ss 1 -i \"$1\" -frames:v 1 -vf scale=960:-2 -q:v 3 -f mjpeg \"$t\" && mv -f \"$t\" \"$2\" || rm -f \"$t\"; }", "sh", of, Walls.thumb(of)]
        onExited: { if (of === th.path) th.ready = true; else Qt.callLater(th.ensure) }
      }
      Image {
        id: pic
        anchors.fill: parent
        source: th.show ? "file://" + th.framePath : ""
        asynchronous: true
        cache: false
        smooth: true
        sourceSize.width: Math.round(Math.max(120, th.wantW) * 1.5)
        sourceSize.height: Math.round(Math.max(68, th.wantW * 9 / 16) * 1.5)
        fillMode: Image.PreserveAspectCrop
        opacity: status === Image.Ready ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.ms(180) } }
      }
      Icon { anchors.centerIn: parent; visible: pic.status !== Image.Ready; name: th.video ? "movie" : "image"; size: 42; color: Theme.dim; on: true }
      Rectangle {
        visible: th.video && pic.status === Image.Ready
        anchors { right: parent.right; top: parent.top; margins: 12 }
        width: 34; height: 34; radius: 17; color: Theme.tint(Theme.bg, 0.72)
        Icon { anchors.centerIn: parent; name: "play_arrow"; on: true; size: 21; color: Theme.fg }
      }
    }
  }
}
