import QtQuick
import QtQuick.Shapes
import qs.core

// Akari's paper lantern. It swings to music, waits while the music is paused, sleeps when there is nothing to do and waves goodbye.
// It only moves while it is on screen.
Item {
  id: root
  property string mood: "rest"         // music, rest, sleep or bye
  readonly property bool asleep: mood === "sleep"
  readonly property bool moves: visible && Cfg.o.motion.speed > 0 && !Sys.game
  readonly property color paper: asleep ? Theme.ctl : Theme.dark ? Theme.accent : Theme.all.inversePrimary
  readonly property color wood: asleep ? Theme.line : Theme.dark ? Theme.primaryC : Theme.accent
  readonly property color ink: asleep ? Theme.dim : Theme.dark ? Theme.ink : Theme.primaryInk
  readonly property color rose: asleep ? Theme.line : Theme.dark ? Theme.bad : Theme.third
  implicitWidth: 200; implicitHeight: 200

  component Line: ShapePath { property string d; strokeWidth: 4; strokeColor: root.ink; fillColor: "transparent"; capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin; PathSvg { path: d } }
  component Draw: Shape { width: 200; height: 200; preferredRendererType: Shape.CurveRenderer }

  Item {
    width: 200; height: 200; anchors.centerIn: parent; scale: Math.min(root.width, root.height) / 200
    // The light around it.
    Draw {
      visible: !root.asleep
      ShapePath {
        strokeWidth: -1
        fillGradient: RadialGradient {
          centerX: 100; centerY: 100; centerRadius: 98; focalX: 100; focalY: 100
          GradientStop { position: 0.45; color: Theme.tint(root.paper, 0.34) }
          GradientStop { position: 1; color: Theme.tint(root.paper, 0) }
        }
        PathAngleArc { centerX: 100; centerY: 100; radiusX: 98; radiusY: 98; startAngle: 0; sweepAngle: 360 }
      }
    }
    Item {
      id: body
      property real tilt: 0
      width: 200; height: 200
      transform: Rotation { origin.x: 100; origin.y: 6; angle: body.tilt }
      SequentialAnimation {
        running: root.mood === "music" && root.moves; loops: Animation.Infinite
        onRunningChanged: if (!running) calm.restart()
        NumberAnimation { target: body; property: "tilt"; to: 9; duration: 900; easing.type: Easing.InOutSine }
        NumberAnimation { target: body; property: "tilt"; to: -9; duration: 900; easing.type: Easing.InOutSine }
      }
      NumberAnimation { id: calm; target: body; property: "tilt"; to: 0; duration: Theme.ms(500); easing.type: Easing.OutCubic }

      // The hand behind it, for goodbye.
      Draw {
        id: hand
        visible: root.mood === "bye"
        property real wave: 0
        transform: Rotation { origin.x: 158; origin.y: 104; angle: hand.wave }
        Line { d: "M156 106q22 -6 26 -32"; strokeWidth: 9; strokeColor: root.wood }
        SequentialAnimation {
          running: hand.visible && root.moves; loops: Animation.Infinite
          NumberAnimation { target: hand; property: "wave"; to: 20; duration: 420; easing.type: Easing.InOutSine }
          NumberAnimation { target: hand; property: "wave"; to: -14; duration: 420; easing.type: Easing.InOutSine }
        }
      }
      Draw {
        Line { d: "M100 6V34"; strokeColor: root.wood }
        Line { d: "M93 164V186M100 164V194M107 164V186"; strokeColor: root.rose }
        ShapePath {
          strokeWidth: -1
          fillGradient: RadialGradient {
            centerX: 100; centerY: 106; centerRadius: 70; focalX: 100; focalY: 106
            GradientStop { position: 0; color: root.asleep ? root.paper : Theme.mix(root.paper, "#ffffff", 0.6) }
            GradientStop { position: 1; color: root.paper }
          }
          PathAngleArc { centerX: 100; centerY: 100; radiusX: 66; radiusY: 58; startAngle: 0; sweepAngle: 360 }
        }
        Line { d: "M46 68q54 14 108 0M36 86q64 14 128 0M37 116q63 14 126 0M47 134q53 13 106 0"; strokeWidth: 2.5; strokeColor: Theme.tint(root.wood, root.asleep ? 0.5 : 0.4) }
      }
      Rectangle { x: 70; y: 32; width: 60; height: 14; radius: 7; color: root.wood }
      Rectangle { x: 74; y: 153; width: 52; height: 13; radius: 6.5; color: root.wood }
      // The face.
      Draw {
        visible: root.mood === "music"
        Line { d: "M76 105q7 -9 14 0M110 105q7 -9 14 0" }
        Line { d: "M93 113q7 9 14 0z"; strokeWidth: 1; fillColor: root.ink }
      }
      Draw { visible: root.asleep; Line { d: "M76 102q7 6 14 0M110 102q7 6 14 0" } }
      Item {
        visible: root.mood === "rest" || root.mood === "bye"
        Rectangle { x: 78; y: 97; width: 10; height: 10; radius: 5; color: root.ink }
        Rectangle { x: 112; y: 97; width: 10; height: 10; radius: 5; color: root.ink }
        Draw { Line { d: "M95 112q5 5 10 0"; strokeWidth: 3.5 } }
      }
      Repeater { model: root.mood === "music" ? [65, 125] : []; Rectangle { required property int modelData; x: modelData; y: 109; width: 10; height: 10; radius: 5; color: root.rose; opacity: 0.55 } }
    }
    // Asleep.
    Repeater {
      id: zs
      property real t: 0.35
      model: root.asleep ? 2 : 0
      Txt {
        required property int index
        readonly property real at: (zs.t + index * 0.45) % 1
        x: 152 + index * 14 + at * 10; y: 42 - index * 18 - at * 20; text: "z"; font.pixelSize: 24 - index * 6; weight: Font.Bold; color: Theme.dim
        opacity: Math.sin(at * Math.PI)
      }
      NumberAnimation on t { running: root.asleep && root.moves; from: 0; to: 1; duration: 3200; loops: Animation.Infinite }
    }
  }
}
