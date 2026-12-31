pragma Singleton
import QtQuick
import Quickshell
import qs.core
// Files you parked on the bar. Only their addresses are kept; the files stay where they are.
Singleton {
  id: root
  readonly property var files: Cfg.o.shelf
  readonly property int count: files.length
  property bool lifting: false      // one of them is being dragged out
  function take(urls) { const add = urls.map(String).filter((u) => u.startsWith("file://") && !files.includes(u)); if (add.length) Cfg.set("shelf", files.concat(add).slice(-40)) }
  function drop(u) { Cfg.set("shelf", files.filter((x) => x !== u)) }
  function clear() { Cfg.set("shelf", []) }
  function path(u) { return decodeURIComponent(u.replace("file://", "")) }
  function name(u) { return path(u).split("/").pop() }
  function pic(u) { return /\.(png|jpe?g|webp|gif|svg|bmp)$/i.test(u) }
  function icon(u) { return /\.(mp4|mkv|webm|mov)$/i.test(u) ? "movie" : /\.(mp3|flac|ogg|wav|m4a)$/i.test(u) ? "music_note" : /\.(zip|7z|gz|xz|zst|rar)$/i.test(u) ? "folder_zip" : /\.pdf$/i.test(u) ? "picture_as_pdf" : /\/$/.test(u) ? "folder" : "draft" }
}
