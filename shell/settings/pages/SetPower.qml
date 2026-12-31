import QtQuick
import Quickshell.Services.UPower
import qs.settings.pieces
// Settings > Power: the power mode.
SetPick {
  first: true; last: true
  title: "Power mode"; hint: "Needs power-profiles-daemon"; icon: "speed"
  options: [[PowerProfile.PowerSaver, "Saver", "energy_savings_leaf"], [PowerProfile.Balanced, "Balanced", "balance"], [PowerProfile.Performance, "Performance", "rocket_launch"]].filter((x) => x[0] !== PowerProfile.Performance || PowerProfiles.hasPerformanceProfile)
  value: PowerProfiles.profile
  onPicked: (v) => PowerProfiles.profile = v
}
