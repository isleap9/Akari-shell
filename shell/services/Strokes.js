.pragma library
// How wtype has to be called to type a text: a list of its arguments, for one call or more.
// It numbers its keys from 1 as new characters come along, and those are the numbers of a real keyboard. Most programs look at the
// character, but Chrome and everything built on it looks at the number too: the 14th would be Backspace, and the 28th Enter. So
// those are given to placeholders, which are only let go of and never pressed.
var NOT = [1, 14, 15, 28, 29, 42]     // Escape, Backspace, Tab, Enter, Control, Shift
var LAST = 53                         // after this come Shift, Alt, Caps lock and the F keys
function of(text) {
  var calls = [], call, used, known, piece = ""
  function flush() { if (piece) call.push(piece); piece = "" }
  function begin() { call = []; used = 0; known = {}; calls.push(call) }
  begin()
  Array.from(text).forEach(function (c) {
    if (!known["c" + c]) {
      if (used >= LAST) { flush(); begin() }
      while (NOT.indexOf(used + 1) >= 0) { flush(); call.push("-p", "braille_dot_" + (NOT.indexOf(used + 1) + 1)); used++ }
      used++; known["c" + c] = true
    }
    // At the start of a piece it would be an option.
    if (c === "-") { flush(); call.push("-k", "minus") } else piece += c
  })
  flush()
  return calls
}
