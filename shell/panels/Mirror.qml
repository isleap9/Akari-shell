import QtQuick
import QtMultimedia
import qs.core
import qs.ui
// The webcam, flipped like a mirror. The camera is only on while this is open.
Item {
  id: root
  readonly property bool found: devices.videoInputs.length > 0
  MediaDevices { id: devices }
  CaptureSession { camera: Camera { active: root.found } videoOutput: out }
  VideoOutput { id: out; anchors.fill: parent; fillMode: VideoOutput.PreserveAspectCrop; transform: Scale { origin.x: out.width / 2; xScale: -1 } }
  Txt { anchors.centerIn: parent; visible: !root.found; text: "No camera found"; color: Theme.dim }
}
