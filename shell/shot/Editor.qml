import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.core
import qs.services
import qs.ui

// The screenshot editor. Every change is a step: { crop, marks }, and undo and redo walk through them. What is saved is `page`,
// drawn once more at the picture's own size. The file it came from stays as it is, unless you choose to replace it.
FloatingWindow {
  id: win
  required property string modelData     // the file
  readonly property int roomy: screen?.height ?? 1080
  title: "Edit screenshot"
  implicitWidth: Math.round(Math.max(940, Math.min((screen?.width ?? 1920) * 0.8, pic.implicitWidth + 64))); implicitHeight: Math.round(Math.max(600, Math.min(roomy * 0.85, pic.implicitHeight + 170)))
  minimumSize: Qt.size(900, 480)
  color: Theme.glass
  onVisibleChanged: if (!visible) Shots.closed(modelData)

  // Where the preview was, the pointer is on another window again, and that gets the keyboard. So ask for it once the preview is gone.
  Timer { interval: Theme.ms(520) + 80; running: true; onTriggered: Hyprland.dispatch(Hyprland.usingLua ? "hl.dsp.focus({ window = \"title:^Edit screenshot$\" })" : "focuswindow title:^Edit screenshot$") }

  // ---- steps ----
  property var steps: [{ crop: null, marks: [] }]
  property int at: 0
  property int kept: 0                   // the step that was saved or copied last
  readonly property var now: steps[at]
  function push(change) { steps = steps.slice(0, at + 1).concat([Object.assign({}, now, change)]); if (kept > at) kept = -1; at++ }
  function undo() { finish(); if (at > 0) at--; frame = null }
  function redo() { finish(); if (at < steps.length - 1) at++; frame = null }
  function add(m) { push({ marks: now.marks.concat([m]) }) }

  // ---- tools ----
  readonly property var tools: [["crop", "crop", "Crop", "C"], ["pen", "stylus", "Pen", "P"], ["arrow", "north_east", "Arrow", "A"], ["box", "rectangle", "Box", "B"], ["text", "title", "Text", "T"], ["pixel", "grid_on", "Pixelate", "X"], ["blur", "blur_on", "Blur", "U"]]
  // These go into the picture, so they stay the same in every theme.
  readonly property var inks: ["#e5484d", "#f5a524", "#30a46c", "#3e8bff", "#ffffff", "#111111"]
  property string tool: "pen"
  property string ink: inks[0]
  property int thick: 1
  function pick(t) { finish(); tool = t; if (t === "crop") frame = now.crop ?? full }
  // As thick as it looks here, whatever the size of the picture.
  function size(t) { const s = t === "text" ? [18, 28, 44] : t === "pixel" || t === "blur" ? [10, 16, 26] : [3, 6, 12]; return Math.max(2, s[thick] / holder.scale) }

  readonly property rect full: Qt.rect(0, 0, pic.implicitWidth, pic.implicitHeight)
  property var frame: null               // the crop that is being chosen
  readonly property bool cropping: tool === "crop"
  readonly property rect sel: frame ?? now.crop ?? full
  readonly property rect view: cropping ? full : now.crop ?? full
  property var live: null                // what is being drawn
  property bool typing: false
  function finish() {
    if (typing) { typing = false; const t = words.text.trim(); if (t) add({ t: "text", c: ink, w: words.font.pixelSize, x0: words.x + view.x, y0: words.y + view.y, x1: 0, y1: 0, text: t }); words.text = ""; face.forceActiveFocus() }
    if (cropping && frame) { const a = now.crop ?? full, r = Qt.rect(Math.round(frame.x), Math.round(frame.y), Math.round(frame.width), Math.round(frame.height)); frame = null; if (r.x !== a.x || r.y !== a.y || r.width !== a.width || r.height !== a.height) push({ crop: r }) }
  }

  // ---- out ----
  property bool busy: false
  property string trouble: ""
  property bool asking: false
  function grab(to, then) {
    if (busy || pic.status !== Image.Ready) return
    finish(); if (cropping) tool = "pen"
    busy = true; trouble = ""; asking = false
    const ok = page.grabToImage((r) => { if (r.saveToFile(to)) then(); else { busy = false; trouble = "Couldn't save" } }, Qt.size(view.width, view.height))
    if (!ok) { busy = false; trouble = "Couldn't save" }
  }
  function copy() {
    const f = (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/akari-edit-" + Date.now() + ".png"
    grab(f, () => { Sys.sh("wl-copy --type image/png < " + Sys.q(f) + "; rm -f " + Sys.q(f)); busy = false; kept = at; done.restart() })
  }
  // Beside the original, or in its place once that is in the bin. The result is copied, and comes back as the preview.
  function save(replace) {
    const dir = modelData.slice(0, modelData.lastIndexOf("/")), part = dir + "/.akari-edit-" + Date.now() + ".png"
    grab(part, () => {
      out.command = ["sh", "-c", 'part=$1; old=$2; new=$old; if [ "$3" = yes ]; then if [ -e "$old" ]; then gio trash "$old" || { rm -f "$part"; exit 1; }; fi; '
        + 'else b=${old%.*}_edited; new=$b.png; i=2; while [ -e "$new" ]; do new=$b-$i.png; i=$((i+1)); done; fi; mv -n "$part" "$new" && [ ! -e "$part" ] || exit 1; wl-copy --type image/png < "$new"; echo "$new"', "sh", part, modelData, replace ? "yes" : "no"]
      out.running = true
    })
  }
  Process {
    id: out
    property string file: ""
    stdout: StdioCollector { onStreamFinished: out.file = text.trim() }
    onExited: (code) => { win.busy = false; if (code) win.trouble = "Couldn't save. Nothing changed"; else { Shots.show(out.file || win.modelData); Shots.closed(win.modelData) } }
  }
  Timer { id: done; interval: 1500 }
  function quit() { finish(); if (at > 0 && kept !== at && !asking) asking = true; else Shots.closed(modelData) }

  Item {
    id: face
    anchors.fill: parent
    focus: true
    Keys.onEscapePressed: { if (win.asking) win.asking = false; else if (win.cropping) { win.frame = null; win.tool = "pen" } else win.quit() }
    Keys.onReturnPressed: if (win.cropping) win.pick("pen")
    Keys.onEnterPressed: if (win.cropping) win.pick("pen")
    Shortcut { sequences: ["Ctrl+Z"]; onActivated: win.undo() }
    Shortcut { sequences: ["Ctrl+Shift+Z", "Ctrl+Y"]; onActivated: win.redo() }
    Shortcut { sequences: ["Ctrl+S"]; onActivated: win.save(false) }
    Shortcut { sequences: ["Ctrl+C"]; enabled: !win.typing; onActivated: win.copy() }
    Repeater { model: win.tools; Item { required property var modelData; Shortcut { sequences: [modelData[3]]; enabled: !win.typing; onActivated: win.pick(modelData[0]) } } }

    RowLayout {
      id: head
      anchors { left: parent.left; right: parent.right; top: parent.top; margins: 16 }
      spacing: 6
      Repeater {
        model: win.tools
        Pad { required property var modelData; tone: "tonal"; toggle: true; size: 22; on: win.tool === modelData[0]; icon: modelData[1]; text: on ? modelData[2] : ""; Accessible.name: modelData[2]; onClicked: win.pick(modelData[0]) }
      }
      Item { Layout.fillWidth: true }
      Pad { tone: "tonal"; size: 22; icon: "undo"; Accessible.name: "Undo"; enabled: win.at > 0; onClicked: win.undo() }
      Pad { tone: "tonal"; size: 22; icon: "redo"; Accessible.name: "Redo"; enabled: win.at < win.steps.length - 1; onClicked: win.redo() }
      Pad { Layout.leftMargin: 10; tone: "text"; size: 22; icon: "close"; Accessible.name: "Close the editor"; onClicked: win.quit() }
    }

    Item {
      id: room
      anchors { left: parent.left; right: parent.right; top: head.bottom; bottom: foot.top; margins: 16 }
      Item {
        id: holder
        width: win.view.width; height: win.view.height
        transformOrigin: Item.TopLeft
        readonly property real fits: Math.min(room.width / Math.max(1, width), room.height / Math.max(1, height))
        scale: fits >= 1 ? Math.min(3, Math.floor(fits)) : Math.max(0.01, fits)      // enlarged by whole steps only, so it stays sharp
        x: Math.round((room.width - width * scale) / 2); y: Math.round((room.height - height * scale) / 2)
        Item {
          id: page
          anchors.fill: parent; clip: true
          Item {
            id: sheet
            x: -win.view.x; y: -win.view.y; width: win.full.width; height: win.full.height
            Image { id: pic; source: Shots.address(win.modelData); cache: false; mipmap: true }
            Repeater { model: ScriptModel { values: win.now.marks } Mark { required property var modelData; m: modelData; base: pic } }
            Loader { anchors.fill: parent; active: !!win.live; sourceComponent: Mark { m: win.live; base: pic } }
          }
        }
        MouseArea {
          id: hand
          anchors { fill: parent; margins: -12 / holder.scale }      // so a crop's edges can be caught from outside too
          property var grip: null
          property point from
          property rect was
          readonly property real reach: 12 / holder.scale
          hoverEnabled: true
          cursorShape: win.cropping ? shape(edges(mouseX, mouseY)) : win.tool === "text" ? Qt.IBeamCursor : Qt.CrossCursor
          function spot(e) { return Qt.point(Math.max(0, Math.min(holder.width, e.x + x)) + win.view.x, Math.max(0, Math.min(holder.height, e.y + y)) + win.view.y) }
          // Which edges of the crop are under this point: l, r, t, b, "in" the middle of it or "" outside.
          function edges(mx, my) {
            const s = win.sel, px = mx + x, py = my + y, n = (a, b) => Math.abs(a - b) <= reach
            if (px < s.x - reach || px > s.x + s.width + reach || py < s.y - reach || py > s.y + s.height + reach) return ""
            return (n(px, s.x) ? "l" : n(px, s.x + s.width) ? "r" : "") + (n(py, s.y) ? "t" : n(py, s.y + s.height) ? "b" : "") || "in"
          }
          function shape(g) { return g === "in" ? Qt.SizeAllCursor : g === "lt" || g === "rb" ? Qt.SizeFDiagCursor : g === "rt" || g === "lb" ? Qt.SizeBDiagCursor : g === "l" || g === "r" ? Qt.SizeHorCursor : g ? Qt.SizeVerCursor : Qt.CrossCursor }
          onPressed: (e) => {
            win.asking = false
            const p = spot(e)
            from = p
            if (win.cropping) { const whole = win.sel.width >= win.full.width && win.sel.height >= win.full.height, g = edges(e.x, e.y); was = win.sel; grip = g === "in" && whole ? "" : g; return }
            if (win.typing) { win.finish(); return }
            if (win.tool === "text") { words.font.pixelSize = win.size("text"); words.x = p.x - win.view.x; words.y = p.y - win.view.y - words.font.pixelSize * 0.6; win.typing = true; words.forceActiveFocus(); return }
            win.live = win.tool === "pen" ? { t: "pen", c: win.ink, w: win.size("pen"), pts: [p], x0: 0, y0: 0, x1: 0, y1: 0 } : { t: win.tool, c: win.ink, w: win.size(win.tool), x0: p.x, y0: p.y, x1: p.x, y1: p.y }
          }
          onPositionChanged: (e) => {
            if (!pressed) return
            const p = spot(e), dx = p.x - from.x, dy = p.y - from.y
            if (win.cropping) {
              let l = was.x, t = was.y, r = l + was.width, b = t + was.height
              if (grip === "in") { l = Math.max(0, Math.min(win.full.width - was.width, l + dx)); t = Math.max(0, Math.min(win.full.height - was.height, t + dy)); r = l + was.width; b = t + was.height }
              else if (!grip) { if (Math.abs(dx) < 4 && Math.abs(dy) < 4) return; l = Math.min(from.x, p.x); r = Math.max(from.x, p.x); t = Math.min(from.y, p.y); b = Math.max(from.y, p.y) }
              else { if (grip.includes("l")) l = Math.min(p.x, r - 8); if (grip.includes("r")) r = Math.max(p.x, l + 8); if (grip.includes("t")) t = Math.min(p.y, b - 8); if (grip.includes("b")) b = Math.max(p.y, t + 8) }
              win.frame = Qt.rect(l, t, Math.max(1, r - l), Math.max(1, b - t))
              return
            }
            if (!win.live) return
            if (win.tool === "pen") { const q = win.live.pts[win.live.pts.length - 1]; if (Math.hypot(p.x - q.x, p.y - q.y) * holder.scale > 2) win.live = Object.assign({}, win.live, { pts: win.live.pts.concat([p]) }) }
            else win.live = Object.assign({}, win.live, { x1: p.x, y1: p.y })
          }
          onReleased: { const m = win.live; win.live = null; if (m && (m.t === "pen" || Math.hypot(m.x1 - m.x0, m.y1 - m.y0) * holder.scale > 4)) win.add(m) }
          onCanceled: win.live = null
        }
        // What the crop takes away, and its corners.
        Item {
          id: cut
          anchors.fill: parent; visible: win.cropping
          readonly property rect s: win.sel
          readonly property real u: 1 / holder.scale
          component Shade: Rectangle { color: Qt.rgba(0, 0, 0, 0.6) }
          Shade { width: parent.width; height: cut.s.y }
          Shade { y: cut.s.y + cut.s.height; width: parent.width; height: parent.height - y }
          Shade { y: cut.s.y; width: cut.s.x; height: cut.s.height }
          Shade { x: cut.s.x + cut.s.width; y: cut.s.y; width: parent.width - x; height: cut.s.height }
          Rectangle { x: cut.s.x; y: cut.s.y; width: cut.s.width; height: cut.s.height; color: "transparent"; border { width: 2 * cut.u; color: Theme.accent } }
          Repeater { model: 4; Rectangle { required property int index; width: 14 * cut.u; height: width; radius: width / 2; color: Theme.accent; x: cut.s.x + (index % 2 ? cut.s.width : 0) - width / 2; y: cut.s.y + (index > 1 ? cut.s.height : 0) - height / 2 } }
        }
        TextEdit {
          id: words
          visible: win.typing; enabled: win.typing
          color: win.ink; selectByMouse: true; selectionColor: Theme.accent; selectedTextColor: Theme.ink; renderType: TextEdit.CurveRendering; textFormat: TextEdit.PlainText
          font { family: Theme.font; weight: Font.DemiBold }
          Keys.onEscapePressed: { text = ""; win.finish() }
          Keys.onReturnPressed: (e) => { if (e.modifiers & Qt.ShiftModifier) e.accepted = false; else win.finish() }
          Keys.onEnterPressed: win.finish()
          Rectangle { z: -1; anchors { fill: parent; margins: -6 / holder.scale } radius: 8 / holder.scale; color: "transparent"; border { width: 1.5 / holder.scale; color: Theme.accent } }
        }
      }
    }

    RowLayout {
      id: foot
      anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 16 }
      height: 40; spacing: 8
      Row {
        visible: !win.asking && !win.cropping && win.tool !== "pixel" && win.tool !== "blur"; spacing: 8
        Repeater {
          model: win.inks
          Rectangle {
            required property string modelData
            readonly property bool on: win.ink === modelData
            width: 30; height: 30; radius: on ? 10 : 15; color: modelData; border { width: on ? 3 : 1; color: on ? Theme.accent : Theme.line }
            Behavior on radius { Move { base: 260 } }
            Accessible.role: Accessible.Button; Accessible.name: "Colour " + modelData
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: win.ink = parent.modelData }
          }
        }
      }
      Row {
        visible: !win.asking && !win.cropping; spacing: 4; Layout.leftMargin: 8
        Repeater {
          model: ["Small", "Medium", "Large"]
          Rectangle {
            required property string modelData
            required property int index
            readonly property bool on: win.thick === index
            width: 34; height: 34; radius: on ? 12 : 17; color: on ? Theme.accent : Theme.ctl
            Behavior on radius { Move { base: 260 } }
            Accessible.role: Accessible.Button; Accessible.name: modelData
            Rectangle { anchors.centerIn: parent; width: 6 + parent.index * 5; height: width; radius: width / 2; color: parent.on ? Theme.ink : Theme.dim }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { win.thick = parent.index; if (win.typing) words.font.pixelSize = win.size("text") } }
          }
        }
      }
      Say { visible: win.cropping && !win.asking; text: Math.round(win.sel.width) + " × " + Math.round(win.sel.height); color: Theme.dim }
      Pad { visible: win.cropping && !win.asking; tone: "tonal"; size: 20; icon: "check"; text: "Crop"; onClicked: win.pick("pen") }
      Say { visible: win.asking; text: "Close without saving your changes?" }
      Say { visible: !win.asking; Layout.fillWidth: true; text: win.trouble; color: Theme.bad; horizontalAlignment: Text.AlignRight }
      Item { visible: win.asking; Layout.fillWidth: true }
      Pad { visible: win.asking; tone: "tonal"; text: "Keep editing"; onClicked: win.asking = false }
      Pad { visible: win.asking; fill: Theme.badC; ink: Theme.badInk; text: "Close"; onClicked: Shots.closed(win.modelData) }
      Pad { visible: !win.asking; enabled: !win.busy; tone: "tonal"; size: 20; icon: done.running ? "check" : "content_copy"; text: "Copy"; onClicked: win.copy() }
      Pad { visible: !win.asking; enabled: !win.busy; tone: "tonal"; size: 20; icon: "swap_horiz"; text: "Replace original"; onClicked: win.save(true) }
      Pad { visible: !win.asking; enabled: !win.busy; size: 20; icon: "save"; text: "Save a copy"; onClicked: win.save(false) }
    }
  }
}
