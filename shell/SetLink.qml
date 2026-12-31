import QtQuick
// A row that opens another page.
SetRow {
  tap: true; Accessible.role: Accessible.Link
  Icon { name: "chevron_right"; size: 24; color: Theme.dim }
}
