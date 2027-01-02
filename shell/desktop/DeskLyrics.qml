import QtQuick
import QtQuick.Effects
import Quickshell
import qs.core
import qs.services
import qs.ui
// The synced lyrics on the wallpaper, small between the visualiser's bars or large across the screen (`desk.lyricsStyle`).
// DeskVis.qml asks for them and says how much room there is.
Item {
  id: root
  required property DeskVis vis

  // Small: Caelestia's, centred in the gap the visualiser leaves for them.
  Item {
    id: lyricBox
    visible: opacity > 0
    opacity: root.vis.gap ? 1 : 0
    width: root.vis.lyricsW; height: 220
    anchors.horizontalCenter: parent.horizontalCenter
    anchors.bottom: parent.bottom
    anchors.bottomMargin: 34
    Behavior on opacity { NumberAnimation { duration: Theme.ms(220) } }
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
      onWidthChanged: Qt.callLater(follow)
      NumberAnimation { id: glide; target: verse; property: "contentY"; duration: Theme.ms(600); easing.type: Easing.OutCubic }
      Connections { target: Lyrics; function onAtChanged() { verse.follow() } }
      delegate: Say {
        id: line
        required property var modelData
        required property int index
        readonly property bool here: index === Lyrics.at
        readonly property real at: y - verse.contentY + height / 2
        width: ListView.view.width; text: modelData.s || ". . ."; wrapMode: Text.Wrap; pt: 14; horizontalAlignment: Text.AlignHCenter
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

  // Large: the line being sung grows in, the one before it shrinks away, the next one waits below.
  Item {
    id: stage
    visible: opacity > 0
    opacity: root.vis.large && (Lyrics.lines.length > 0 || Desk.edit) ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: Theme.ms(300) } }
    readonly property string place: Cfg.o.desk.lyricsPlace
    readonly property real base: Math.min(root.width * 0.075, root.height * 0.13)
    readonly property real mid: root.height * 0.42
    readonly property real small: 0.34
    readonly property real space: base * 0.45
    property real tall: base * 2          // of the line being sung
    x: Math.round(place === "left" ? root.width * 0.07 : place === "right" ? root.width * 0.93 - width : (root.width - width) / 2)
    width: Math.round(root.width * 0.66); height: root.height
    Repeater {
      model: ScriptModel {
        objectProp: "i"
        values: stage.visible ? Lyrics.lines.length ? Lyrics.lines.slice(Math.max(0, Lyrics.at - 2), Math.max(0, Lyrics.at) + 3) : [{ i: 0, s: "Lyrics show up here" }] : []
      }
      Txt {
        id: big
        required property var modelData
        readonly property int away: modelData.i - (Lyrics.lines.length ? Lyrics.at : 0)
        readonly property bool here: away === 0
        readonly property int long: modelData.s.length
        width: stage.width; text: modelData.s; wrapMode: Text.Wrap; maximumLineCount: 3; lineHeight: 0.94
        horizontalAlignment: stage.place === "left" ? Text.AlignLeft : stage.place === "right" ? Text.AlignRight : Text.AlignHCenter
        font.pixelSize: Math.round(stage.base * (long > 75 ? 0.58 : long > 45 ? 0.74 : 1)); weight: Font.Bold; renderType: Text.QtRendering
        color: here ? Theme.accent : Theme.fg
        transformOrigin: stage.place === "left" ? Item.TopLeft : stage.place === "right" ? Item.TopRight : Item.Top
        scale: here ? 1 : stage.small
        opacity: here ? 1 : away === -1 ? 0.45 : away === 1 ? 0.6 : 0
        y: here ? stage.mid - height / 2 : away < 0 ? stage.mid - stage.tall / 2 - (stage.space + height * stage.small) * -away : stage.mid + stage.tall / 2 + stage.space * away
        Binding { when: big.here; target: stage; property: "tall"; value: big.height; restoreMode: Binding.RestoreNone }
        Behavior on y { Move { base: 560 } }
        Behavior on scale { Move { base: 560 } }
        Behavior on opacity { NumberAnimation { duration: Theme.ms(400) } }
        Behavior on color { ColorAnimation { duration: Theme.ms(300) } }
        layer.enabled: here || away === -1
        layer.effect: MultiEffect { shadowEnabled: true; shadowColor: Theme.dark ? "black" : "white"; shadowOpacity: 0.45; shadowBlur: 0.7 }
      }
    }
  }
}
