import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import qs.core
import qs.services
import qs.settings.pieces
import qs.ui

// Settings > Wallpapers: search wallhaven.cc, then download a picture into the wallpaper folder.
ColumnLayout {
  id: root
  signal picked(string path)
  property bool showFilters: false
  property string fail: ""
  property string target: ""         // the screen to put it on, or all of them
  property string waiting: ""
  property string savedId: ""
  property string savedPath: ""

  spacing: 8
  readonly property string status: {
    if (fail) return fail
    if (waiting) return "Downloading..."
    if (Wallhaven.error) return Wallhaven.error
    if (Wallhaven.loading) return Wallhaven.count ? "Loading more..." : "Searching Wallhaven..."
    if (Wallhaven.count) {
      const many = Wallhaven.total ? Wallhaven.total + (Wallhaven.total === 1 ? " result" : " results")
        : Wallhaven.count + (Wallhaven.count === 1 ? " result" : " results")
      const more = Wallhaven.page < Wallhaven.lastPage ? ", scroll for more" : ""
      const used = savedPath && Walls.of(target || Sys.mainScreen) === savedPath ? " · Using this wallpaper" : ""
      return many + more + used
    }
    return ""
  }
  readonly property bool bad: !!fail || !!Wallhaven.error
  readonly property string emptyText: fail ? fail
    : Wallhaven.error ? Wallhaven.error
    : Wallhaven.loading ? "Searching Wallhaven..."
    : Wallhaven.query ? "No wallpapers for \"" + Wallhaven.query + "\""
    : "No wallpapers to show"

  function open() {
    showFilters = false
    fail = ""
    if (!Wallhaven.count && !Wallhaven.loading) Wallhaven.search(Wallhaven.query)
    Qt.callLater(() => search.input.forceActiveFocus())
  }
  function runSearch() {
    showFilters = false
    fail = ""
    filters.sync()
    hv.currentIndex = -1
    hv.contentY = 0
    Wallhaven.search(search.input.text)
  }
  function use(it) {
    if (!it || Wallhaven.savingId) return
    fail = ""
    const id = String(it.id ?? "")
    waiting = id
    Wallhaven.download(it, (path) => {
      if (root.waiting !== id) return
      root.waiting = ""
      root.savedId = id
      root.savedPath = path
      Walls.put(path, root.target)
      Walls.scan()
      root.picked(path)
    }, (msg) => {
      if (root.waiting !== id) return
      root.waiting = ""
      root.fail = msg
    })
  }
  Component.onDestruction: if (root.waiting) { Wallhaven.detach(); root.waiting = "" }

  RowLayout {
    Layout.fillWidth: true
    spacing: 8
    SetInput {
      id: search
      Layout.fillWidth: true
      Layout.minimumWidth: 140
      icon: "search"
      hint: "Search Wallhaven: tag, @user, id:123, type:png, like:ID"
      value: Wallhaven.query
      onReturned: root.runSearch()
    }
    SetTap {
      pt: 12; pad: 8; size: 20; icon: "search"; text: "Search"
      onClicked: root.runSearch()
    }
    SetTap {
      pt: 12; pad: 8; size: 20; tone: "tonal"; toggle: true
      on: root.showFilters || Wallhaven.filterCount > 0
      icon: root.showFilters ? "grid_view" : "tune"
      text: root.showFilters ? "Results" : "Filters" + (Wallhaven.filterCount ? " (" + Wallhaven.filterCount + ")" : "")
      Accessible.name: root.showFilters ? "Show Wallhaven results" : "Wallhaven filters"
      onClicked: {
        if (root.showFilters) root.runSearch()
        else { root.showFilters = true; filters.refresh() }
      }
    }
  }

  Say {
    Layout.fillWidth: true
    Layout.leftMargin: 8
    visible: text !== ""
    elide: Text.ElideRight
    text: root.status
    pt: 11
    color: root.bad ? Theme.bad : Theme.dim
  }

  SetHavenFilters {
    id: filters
    visible: root.showFilters
    Layout.fillWidth: true
    onApplied: root.runSearch()
  }

  GridView {
    id: hv
    readonly property int across: width > 560 ? 4 : 3
    Layout.fillWidth: true; Layout.leftMargin: -8; Layout.rightMargin: -8
    Layout.preferredHeight: count ? Math.min(4, Math.ceil(count / across)) * cellHeight : 0
    visible: !root.showFilters && count > 0
    clip: true
    model: Wallhaven.items
    cellWidth: Math.floor(width / across)
    cellHeight: Math.ceil((cellWidth - 16) * 9 / 16) + 28
    boundsBehavior: Flickable.StopAtBounds
    activeFocusOnTab: true
    currentIndex: -1
    onActiveFocusChanged: if (activeFocus && currentIndex < 0 && count > 0) currentIndex = 0
    onCountChanged: if (activeFocus && currentIndex < 0 && count > 0) currentIndex = 0
    onContentYChanged: {
      if (!Wallhaven.loading && !Wallhaven.error && Wallhaven.page < Wallhaven.lastPage && contentHeight > height && contentY + height > contentHeight - 180) Wallhaven.more()
    }
    Accessible.role: Accessible.List; Accessible.name: "Wallhaven wallpapers"
    Keys.onReturnPressed: (e) => { root.use(Wallhaven.itemAt(currentIndex)); e.accepted = true }
    Keys.onEnterPressed: (e) => { root.use(Wallhaven.itemAt(currentIndex)); e.accepted = true }
    Keys.onSpacePressed: (e) => { root.use(Wallhaven.itemAt(currentIndex)); e.accepted = true }

    delegate: Item {
      id: wc
      required property string wid
      required property string thumb
      required property string resolution
      required property int index
      readonly property bool busy: Wallhaven.savingId === wid
      readonly property bool here: hv.activeFocus && hv.currentIndex === index
      readonly property bool hovered: ma.containsMouse
      readonly property bool used: root.savedId === wid && root.savedPath !== "" && Walls.of(root.target || Sys.mainScreen) === root.savedPath
      width: hv.cellWidth; height: hv.cellHeight
      Accessible.role: Accessible.ListItem; Accessible.name: "Wallhaven picture " + resolution; Accessible.selected: used

      ClippingRectangle {
        id: wface
        x: 8; y: 2
        width: parent.width - 16
        height: width * 9 / 16
        radius: Math.min(20, Theme.radius)
        color: Theme.card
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
          opacity: wc.hovered && !wc.busy ? 0.1 : 0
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
        Rectangle {
          visible: wc.used && !wc.busy
          anchors { right: parent.right; top: parent.top; margins: 8 }
          width: 28; height: 28; radius: 14; color: Theme.accent
          Icon { anchors.centerIn: parent; name: "check"; on: true; size: 18; color: Theme.ink }
        }
      }
      Rectangle {
        anchors.fill: wface
        radius: wface.radius
        color: "transparent"
        border.width: wc.here || wc.used ? 2 : 0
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
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Wallhaven.savingId ? Qt.ArrowCursor : Qt.PointingHandCursor
        enabled: !Wallhaven.savingId
        onPressed: { hv.forceActiveFocus(); hv.currentIndex = wc.index }
        onClicked: root.use(Wallhaven.itemAt(wc.index))
      }
    }
  }

  SetEmpty {
    visible: !root.showFilters && hv.count === 0
    first: true; last: true
    icon: root.bad ? "cloud_off" : Wallhaven.loading ? "hourglass_empty" : "hide_image"
    text: root.emptyText
  }
}
