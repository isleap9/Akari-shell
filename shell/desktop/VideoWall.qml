import QtQuick
import QtMultimedia
// A video as the wallpaper. In its own file, so the shell still starts without qt6-multimedia.
Item {
  id: root
  property string path
  property bool play: true
  property int fill: VideoOutput.PreserveAspectCrop
  MediaPlayer { id: mp; source: root.path ? "file://" + root.path : ""; loops: MediaPlayer.Infinite; videoOutput: out; onSourceChanged: root.sync() }
  VideoOutput { id: out; anchors.fill: parent; fillMode: root.fill }
  onPlayChanged: sync()
  Component.onCompleted: sync()
  function sync() { play ? mp.play() : mp.pause() }
}
