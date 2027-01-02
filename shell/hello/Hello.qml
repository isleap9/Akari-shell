import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.core
import qs.settings.pieces
import qs.services
import qs.ui
import "../core/Schema.js" as Schema

// Akari Hello: a friendly welcome window for optional packages, settings links and help.
// Loaded only while open. Installed state is refreshed on open and after the install terminal closes.
Scope {
  id: root
  property string page: "welcome"
  property var info: ({ multilib: false, groups: [] })
  property var chosen: ({})
  property bool loading: false
  property bool hasLoaded: false
  property bool busy: false
  property string trouble: ""
  property bool fromMarker: false
  property bool markerChecked: false
  property double installStarted: 0
  readonly property var win: ld.item
  readonly property string stateMarker: Sys.stateDir + "/hello"
  readonly property string runtimeDir: Quickshell.env("XDG_RUNTIME_DIR") || "/tmp"
  readonly property string installPidFile: runtimeDir + "/akari-hello-install"
  readonly property bool noBrowser: Sys.browsersKnown === true && Sys.hasBrowser === false

  readonly property var pages: [
    { id: "welcome", name: "Welcome", icon: "waving_hand" },
    { id: "get", name: "Get more", icon: "add_circle" },
    { id: "yours", name: "Make it yours", icon: "palette" },
    { id: "help", name: "Help", icon: "help" }
  ]
  readonly property string sub: ({
    welcome: "Your desktop is ready. Here is where the rest lives.",
    get: "Pick what else you want. Akari Hello installs it in a terminal.",
    yours: "Open the settings that change how Akari looks and behaves.",
    help: "Check your desktop, see every shortcut, or find the project online."
  })[page] ?? ""

  readonly property var groups: info && info.groups ? info.groups : []
  readonly property var appGroups: groups.filter((g) => (g.items ?? []).length > 0)      // picked one by one
  readonly property var otherGroups: groups.filter((g) => !(g.items ?? []).length)
  readonly property var chosenIds: {
    const out = []
    for (const id in chosen) if (chosen[id]) out.push(id)
    return out
  }
  readonly property int chosenCount: chosenIds.length

  readonly property var mainActions: ["launcher", "dashboard", "controls", "terminal", "files", "browser", "settings", "overview"]
  readonly property var mainIcons: ({
    launcher: "grid_view", dashboard: "dashboard", controls: "tune", terminal: "terminal",
    files: "folder", browser: "public", settings: "settings", overview: "view_carousel"
  })
  readonly property var welcomeKeys: {
    const out = []
    for (const id of mainActions) {
      const b = Cfg.o.keys.find((k) => k.k && k.a === id)
      if (!b) continue
      const a = Schema.ACTIONS.find((x) => x.a === id)
      out.push({ key: b.k, what: a?.n ?? id, icon: mainIcons[id] ?? "keyboard" })
    }
    return out
  }
  readonly property var fixedBinds: [
    { key: "SUPER + 1 to 0", what: "Go to a workspace" },
    { key: "SUPER + SHIFT + 1 to 0", what: "Move the window there" },
    { key: "SUPER + drag", what: "Move a window" },
    { key: "SUPER + right drag", what: "Resize a window" }
  ]
  readonly property var allBinds: Cfg.o.keys.filter((k) => k.k).map((k) => ({
    key: k.k,
    what: k.a === "custom" ? (k.c || "A command") : (Schema.ACTIONS.find((a) => a.a === k.a)?.n ?? k.a)
  })).concat(fixedBinds)

  function show(where) { page = where && pages.some((p) => p.id === where) ? where : "welcome"; ld.active = true }
  function close() { ld.active = false }
  function go(where) { root.page = where; win?.top() }
  function toggle(id) {
    const next = Object.assign({}, chosen)
    if (next[id]) delete next[id]; else next[id] = true
    chosen = next
  }
  function isInstalled(data, id) {
    for (const g of data.groups ?? []) {
      if (g.id === id) return !!g.installed
      for (const it of g.items ?? []) if (it.id === id) return !!it.installed
    }
    return true
  }
  function prune(data) {
    const next = {}
    for (const id in chosen) if (chosen[id] && !isInstalled(data, id)) next[id] = true
    chosen = next
  }
  function refresh() {
    if (listProc.running) { listProc.again = true; return }
    loading = true
    listProc.running = true
  }
  function groupHint(g) {
    if (g.installed) return "Installed"
    let s = g.description || ""
    if ((g.requiresMissing ?? []).length) s += "  ·  Needs " + g.requiresMissing.join(", ")
    if ((g.missing ?? []).length) s += "  ·  " + g.missing.length + (g.missing.length === 1 ? " package missing" : " packages missing")
    return s
  }
  function openSettings(id) {
    root.close()
    Sys.sh("qs -c akari ipc call shell page " + Sys.q(id))
  }
  function waitScript(always) {
    return always
      ? "\"$@\"; s=$?; echo; printf \"Press Enter to close \"; read x; exit $s"
      : "\"$@\" || { echo; printf \"Press Enter to close \"; read x; }"
  }
  function startInstall() {
    const ids = chosenIds.slice()
    if (!ids.length || busy) return
    const args = [Sys.tool, "hello", "install"].concat(ids)
    const cmd = Cfg.o.apps.terminal + " sh -c " + Sys.q(waitScript(false)) + " sh " + args.map(Sys.q).join(" ")
    const token = Date.now().toString(36) + "-" + Math.random().toString(36).slice(2)
    const wrapper = `pidfile=$1; token=$2; cmd=$3
printf '%s %s\\n' "$$" "$token" > "$pidfile" || exit 1
trap 'rm -f -- "$pidfile"' EXIT
trap 'exit 129' HUP
trap 'exit 143' TERM
sh -c "$cmd"`
    busy = true
    installStarted = Date.now()
    Quickshell.execDetached(["setsid", "-f", "sh", "-c", wrapper, "sh", installPidFile, token, cmd])
  }
  function runDoctor() {
    const cmd = Cfg.o.apps.terminal + " sh -c " + Sys.q(waitScript(true)) + " sh " + Sys.q(Sys.tool) + " doctor"
    Quickshell.execDetached(["setsid", "-f", "sh", "-c", cmd])
  }
  function syncInstall() {
    if (checkInstall.running) return
    checkInstall.running = true
  }
  function clearMarker() {
    if (!fromMarker) return
    fromMarker = false
    markerRemove.running = true
  }
  function lookForMarker() {
    if (markerChecked || !Cfg.ready) return
    markerChecked = true
    markerCheck.running = true
  }

  Process {
    id: listProc
    property bool again: false
    command: [Sys.tool, "hello", "list", "--json"]
    stdout: StdioCollector { onStreamFinished: root.listText = text }
    onExited: (code) => {
      if (code === 0) {
        try {
          const d = JSON.parse(root.listText)
          root.info = d
          root.hasLoaded = true
          root.trouble = ""
          root.prune(d)
        } catch (e) { root.trouble = "The package list wasn't valid JSON." }
      } else root.trouble = "Check that the akari command is linked and try again."
      root.loading = false
      if (again) { again = false; root.refresh() }
    }
  }
  property string listText: ""

  Process {
    id: checkInstall
    command: ["sh", "-c", "f=$1; [ -s \"$f\" ] || exit 1; read -r p token < \"$f\"; [ -n \"$p\" ] && [ -n \"$token\" ] && kill -0 \"$p\" 2>/dev/null || exit 1; tr '\\0' '\\n' < \"/proc/$p/cmdline\" 2>/dev/null | grep -Fxq -- \"$token\"", "sh", root.installPidFile]
    onExited: (code) => {
      if (code === 0) { root.busy = true; return }
      if (!root.busy) return
      if (Date.now() - root.installStarted < 1500) return
      root.busy = false
      root.refresh()
      Sys.checkTools()
      Dictate.look()
      Eq.look()
    }
  }
  Timer {
    interval: 500; repeat: true
    running: root.busy && root.win !== null && root.win.visible
    onTriggered: root.syncInstall()
  }

  Process {
    id: markerCheck
    command: ["test", "-e", root.stateMarker]
    onExited: (code) => { if (code === 0) { root.fromMarker = true; root.show("welcome") } }
  }
  Process {
    id: markerRemove
    command: ["rm", "-f", "--", root.stateMarker]
  }
  Connections { target: Cfg; function onReadyChanged() { root.lookForMarker() } }
  Component.onCompleted: { root.lookForMarker(); root.syncInstall() }

  LazyLoader {
    id: ld
    FloatingWindow {
      id: win
      title: "Akari Hello"
      readonly property int tall: Math.round((screen?.height ?? Quickshell.screens[0]?.height ?? 1080) * 0.72)
      readonly property int wide: Math.round((screen?.width ?? Quickshell.screens[0]?.width ?? 1920) * 0.86)
      implicitHeight: Math.max(500, Math.min(760, tall))
      implicitWidth: Math.max(720, Math.min(1040, wide))
      minimumSize: Qt.size(700, 480)
      color: Theme.glass
      onVisibleChanged: {
        if (visible) {
          root.clearMarker()
          root.syncInstall()
          root.refresh()
          face.forceActiveFocus()
          Qt.callLater(win.top)
        } else ld.active = false
      }
      Component.onCompleted: { Qt.callLater(win.top); root.syncInstall() }
      function top() { flick.contentY = -flick.topMargin }

      Item {
        id: face
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: root.close()
        TapHandler { onTapped: face.forceActiveFocus() }

        Rectangle {
          id: header
          anchors { left: parent.left; right: parent.right; top: parent.top }
          height: Math.min(202, Math.max(146, Math.round(face.height * 0.29)))
          color: Theme.tint(Theme.low, Math.min(0.96, Theme.opacity + 0.22))
          bottomLeftRadius: Math.min(38, Theme.radius + 10)
          bottomRightRadius: bottomLeftRadius
          readonly property real hero: Math.max(48, Math.min(92, height - 94))
          readonly property real badge: hero + 18
          readonly property real heroY: Math.max(6, Math.round((height - 56 - badge) / 2))

          Form { x: 18; y: header.heroY; width: header.badge; height: header.badge; kind: "sunny"; color: Theme.primaryC }
          Lantern {
            x: 18 + (header.badge - header.hero) / 2
            y: header.heroY + (header.badge - header.hero) / 2
            width: header.hero; height: header.hero
            mood: root.busy ? "music" : "rest"
          }
          Column {
            x: 18 + header.badge + 14
            y: face.height < 560 ? 10 : 22
            width: Math.max(100, header.width - (18 + header.badge + 14) - 56)
            spacing: 1
            Say { text: "Akari Hello"; pt: face.height < 560 ? 24 : 28; weight: Font.Medium }
            Say { width: parent.width; text: root.sub; pt: 11; color: Theme.dim; wrapMode: Text.Wrap; maximumLineCount: 2 }
          }

          Item {
            id: shut
            anchors { right: parent.right; rightMargin: 10 } y: 10; width: 32; height: 32
            activeFocusOnTab: true
            Accessible.role: Accessible.Button; Accessible.name: "Close Akari Hello"; Accessible.onPressAction: root.close()
            Keys.onReturnPressed: root.close()
            Keys.onSpacePressed: root.close()
            Rectangle { anchors.fill: parent; radius: 16; color: sm.containsMouse ? Theme.tint(Theme.bad, 0.12) : "transparent" }
            Icon { anchors.centerIn: parent; name: "close"; size: 24; color: sm.containsMouse ? Theme.bad : Theme.dim }
            Rectangle { anchors.fill: parent; radius: 16; color: "transparent"; visible: shut.activeFocus; border.width: 2; border.color: Theme.accent }
            MouseArea { id: sm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.close() }
          }

          Row {
            id: tabs
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 20; rightMargin: 20; bottomMargin: 14 }
            spacing: 8
            Repeater {
              model: root.pages
              Rectangle {
                id: tab
                required property var modelData
                required property int index
                readonly property bool here: root.page === modelData.id
                width: (tabs.width - tabs.spacing * (root.pages.length - 1)) / root.pages.length
                height: 42; radius: 21
                color: here ? Theme.primaryC : Theme.tint(Theme.fg, 0.06)
                Behavior on color { ColorAnimation { duration: Theme.ms(220) } }
                Ripple { area: tm; ink: tab.here ? Theme.primaryInk : Theme.fg; radius: 21 }
                Row {
                  anchors.centerIn: parent; spacing: 8
                  Icon { name: tab.modelData.icon; size: 20; on: tab.here; color: tab.here ? Theme.primaryInk : Theme.dim }
                  Say { text: tab.modelData.name; pt: 12; weight: tab.here ? Font.Medium : Font.Normal; color: tab.here ? Theme.primaryInk : Theme.dim }
                }
                MouseArea { id: tm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.go(tab.modelData.id) }
                activeFocusOnTab: true
                Accessible.role: Accessible.PageTab; Accessible.name: tab.modelData.name; Accessible.selected: tab.here
                Accessible.onPressAction: root.go(tab.modelData.id)
                Keys.onReturnPressed: root.go(tab.modelData.id)
                Keys.onSpacePressed: root.go(tab.modelData.id)
                SetFocus { on: tab.activeFocus }
              }
            }
          }
        }

        SetFade {
          id: flick
          anchors { left: parent.left; right: parent.right; top: header.bottom; bottom: parent.bottom }
          anchors { leftMargin: 20; rightMargin: 20; topMargin: 14; bottomMargin: root.page === "get" ? 88 : 0 }
          topMargin: 8; bottomMargin: 22
          contentHeight: body.implicitHeight

          ColumnLayout {
            id: body
            width: Math.min(820, flick.width)
            x: Math.round((flick.width - width) / 2)
            spacing: 8

            // ---- Welcome ----
            ColumnLayout {
              visible: root.page === "welcome"
              Layout.fillWidth: true
              spacing: 8
              SetRow {
                first: true; last: true; icon: "waving_hand"; air: 32
                title: "Welcome to Akari"
                hint: "Your desktop is ready. Pick extra apps and tools in Get more, or make the desktop yours with a wallpaper, colours and a bar you like."
              }
              SetHead { text: "Your main shortcuts" }
              Repeater {
                model: root.welcomeKeys
                SetRow {
                  required property var modelData
                  required property int index
                  first: index === 0
                  last: index === root.welcomeKeys.length - 1
                  icon: modelData.icon
                  title: modelData.key
                  hint: modelData.what
                }
              }
              SetHead { text: "Make it yours" }
              SetLink {
                first: true; last: true; icon: "keyboard_command_key"
                title: "Change shortcuts"
                hint: "These keys come from Settings > Shortcuts, so changes show up here"
                onClicked: root.openSettings("keybinds")
              }
            }

            // ---- Get more ----
            ColumnLayout {
              visible: root.page === "get"
              Layout.fillWidth: true
              spacing: 8
              Say { Layout.leftMargin: 8; text: "Get more"; pt: 22; weight: Font.Medium }
              Say {
                Layout.fillWidth: true; Layout.leftMargin: 8; Layout.rightMargin: 8; Layout.bottomMargin: 6
                text: "Everything here is optional. Mark what you want, then install it in a terminal so you can see what happens and type your own password."
                pt: 11; color: Theme.dim; wrapMode: Text.Wrap
              }
              Say {
                visible: root.noBrowser
                Layout.fillWidth: true; Layout.leftMargin: 8; Layout.rightMargin: 8; Layout.bottomMargin: 6
                text: "You have no browser yet. Pick one below."
                pt: 12; color: Theme.warn; wrapMode: Text.Wrap
              }
              SetRow {
                visible: root.loading && !root.hasLoaded
                first: true; last: true; icon: "hourglass_top"
                title: "Looking at what's installed"
                hint: "This takes a moment"
              }
              SetRow {
                visible: root.trouble !== ""
                first: true; last: true; bad: true; icon: "error"
                title: "Couldn't read the package list"
                hint: root.trouble
              }
              Repeater {
                model: root.appGroups
                ColumnLayout {
                  id: group
                  required property var modelData
                  Layout.fillWidth: true
                  spacing: 8
                  SetHead { text: group.modelData.name }
                  Repeater {
                    model: group.modelData.items
                    SetFlip {
                      required property var modelData
                      required property int index
                      first: index === 0
                      last: index === group.modelData.items.length - 1
                      icon: modelData.icon
                      title: modelData.name
                      hint: modelData.installed ? "Installed" : (modelData.description || "Not installed")
                      on: modelData.installed || !!root.chosen[modelData.id]
                      enabled: !modelData.installed
                      onToggled: root.toggle(modelData.id)
                    }
                  }
                }
              }
              SetHead { visible: root.otherGroups.length > 0; text: "More for your desktop" }
              Repeater {
                model: root.otherGroups
                SetFlip {
                  required property var modelData
                  required property int index
                  first: index === 0
                  last: index === root.otherGroups.length - 1
                  icon: modelData.icon
                  title: modelData.name
                  hint: root.groupHint(modelData)
                  on: modelData.installed || !!root.chosen[modelData.id]
                  enabled: !modelData.installed
                  onToggled: root.toggle(modelData.id)
                }
              }
            }

            // ---- Make it yours ----
            ColumnLayout {
              visible: root.page === "yours"
              Layout.fillWidth: true
              spacing: 8
              Say { Layout.leftMargin: 8; text: "Make it yours"; pt: 22; weight: Font.Medium }
              Say {
                Layout.fillWidth: true; Layout.leftMargin: 8; Layout.rightMargin: 8; Layout.bottomMargin: 6
                text: "These open Akari's own settings for the pieces that change the desktop most."
                pt: 11; color: Theme.dim; wrapMode: Text.Wrap
              }
              SetHead { text: "The desktop" }
              SetLink {
                first: true; icon: "wallpaper"
                title: "Wallpaper"
                hint: "Pictures, videos, Wallhaven and how they change"
                onClicked: root.openSettings("wallpapers")
              }
              SetLink {
                icon: "palette"
                title: "Theme and colours"
                hint: "Light or dark, accent, palette style and ready-made themes"
                onClicked: root.openSettings("colours")
              }
              SetLink {
                last: true; icon: "toolbar"
                title: "Bar"
                hint: "Shape, edge, widgets and how panels open"
                onClicked: root.openSettings("bar")
              }
              SetHead { text: "Everything else" }
              SetLink {
                first: true; last: true; icon: "settings"
                title: "All settings"
                hint: "Fonts, dock, notifications, windows, power and more"
                onClicked: root.openSettings("colours")
              }
            }

            // ---- Help ----
            ColumnLayout {
              visible: root.page === "help"
              Layout.fillWidth: true
              spacing: 8
              Say { Layout.leftMargin: 8; text: "Help"; pt: 22; weight: Font.Medium }
              Say {
                Layout.fillWidth: true; Layout.leftMargin: 8; Layout.rightMargin: 8; Layout.bottomMargin: 6
                text: "Something not working, or looking for a shortcut? Start here."
                pt: 11; color: Theme.dim; wrapMode: Text.Wrap
              }
              SetHead { text: "Check and learn" }
              SetLink {
                first: true; icon: "troubleshoot"
                title: "Run akari doctor"
                hint: "Checks programs, Hyprland, links, settings and the shell log in a terminal"
                onClicked: root.runDoctor()
              }
              SetLink {
                last: true; icon: "open_in_new"
                title: "Akari on GitHub"
                hint: "https://github.com/isleap9/akari-shell"
                onClicked: Qt.openUrlExternally("https://github.com/isleap9/akari-shell")
              }
              SetHead { text: "All keybinds" }
              Repeater {
                model: root.allBinds
                SetRow {
                  required property var modelData
                  required property int index
                  first: index === 0
                  last: index === root.allBinds.length - 1
                  icon: "keyboard"
                  title: modelData.key
                  hint: modelData.what
                }
              }
            }
          }
        }

        Rectangle {
          id: foot
          visible: root.page === "get"
          anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 20; rightMargin: 20; bottomMargin: 12 }
          height: 66; radius: Math.min(33, Theme.radius + 4)
          color: Theme.tint(Theme.card, 0.94)
          RowLayout {
            anchors.fill: parent; anchors.leftMargin: 18; anchors.rightMargin: 10
            spacing: 12
            Say {
              Layout.fillWidth: true
              text: root.busy ? "Installing in the terminal. This list refreshes when it closes."
                : root.chosenCount ? root.chosenCount + " chosen. The terminal stays open if something goes wrong."
                : "Choose what you want, then install it."
              pt: 11; color: Theme.dim; wrapMode: Text.Wrap; maximumLineCount: 2
            }
            SetTap {
              id: installBtn
              tone: "filled"; icon: "download"
              text: root.busy ? "Installing…" : "Install " + root.chosenCount
              enabled: root.chosenCount > 0 && !root.busy
              onClicked: root.startInstall()
            }
          }
        }
      }
    }
  }
}
