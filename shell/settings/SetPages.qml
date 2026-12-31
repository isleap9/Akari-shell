import QtQuick
import QtQuick.Controls.Basic
import qs.core
import qs.ui
import "../core/Places.js" as Places
// Shows one page at a time. Another top page fades and slides up or down; sub-pages come in from the side.
Item {
  id: root
  property string page
  property var path: []                // the pages on the stack, top page first
  property int slide: 0
  signal go(string id, string at)
  function show(id, at) {
    swap.complete()
    const next = Places.chain(id), was = path
    page = id
    if (!was.length) { path = next; fill() }
    else if (next.join() === was.join()) { if (at) seek(at); return }
    else if (next[0] !== was[0]) {
      const order = Places.TOP.map((p) => p.id)
      slide = order.indexOf(next[0]) > order.indexOf(was[0]) ? 28 : -28
      path = next; swap.at = at; swap.start(); return
    } else {
      path = next
      let same = 0
      while (same < next.length && next[same] === was[same]) same++
      if (same === next.length) st.pop(st.get(same - 1))
      else {
        if (same < was.length) st.pop(st.get(same - 1), StackView.Immediate)
        for (let i = same; i < next.length; i++) st.push(one, { pid: next[i] }, i === next.length - 1 ? StackView.PushTransition : StackView.Immediate)
      }
    }
    if (at) seek(at)
  }
  function fill() { st.clear(StackView.Immediate); for (const id of path) st.push(one, { pid: id }, StackView.Immediate) }
  function seek(at) { late.at = at; late.tries = 0; late.restart() }
  function back() { if (path.length > 1) root.go(path[path.length - 2], "") }
  // The page needs a frame to lay itself out first.
  Timer { id: late; property string at; property int tries: 0; interval: 40; onTriggered: if (at && !st.currentItem?.seek(at) && ++tries < 8) restart() }
  Component { id: one; SetPage { onGo: (id, at) => root.go(id, at); onBack: root.back() } }
  Item {
    id: box
    width: parent.width; height: parent.height
    layer.enabled: opacity < 1
    StackView {
      id: st
      anchors.fill: parent; clip: busy
      component Come: Transition {
        id: come
        property int from: 96
        SequentialAnimation {
          PropertyAction { property: "opacity"; value: 0 }
          PauseAnimation { duration: Theme.ms(200) }
          ParallelAnimation { Ease { property: "opacity"; to: 1; slow: true } Ease { property: "x"; from: come.from; to: 0; slow: true } }
        }
      }
      pushEnter: Come {}
      popEnter: Come { from: -96 }
      pushExit: Transition { Ease { property: "opacity"; to: 0 } }
      popExit: Transition { Ease { property: "opacity"; to: 0 } }
    }
  }
  SequentialAnimation {
    id: swap
    property string at
    Ease { target: box; property: "opacity"; to: 0 }
    ScriptAction { script: { root.fill(); if (swap.at) root.seek(swap.at) } }
    ParallelAnimation {
      Ease { target: box; property: "opacity"; from: 0; to: 1; slow: true }
      Ease { target: box; property: "y"; from: root.slide; to: 0; slow: true }
    }
  }
}
