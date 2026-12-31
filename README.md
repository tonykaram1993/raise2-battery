# raise2-battery

Shows the battery percentage of a Dygma Raise 2 wireless keyboard in the macOS menu bar,
without Bazecor.

<picture><source media="(prefers-color-scheme: dark)" srcset="docs/menu-dark.png"><img src="docs/menu-light.png" alt="The menu bar item with the left half at 82% and the right half at 79%, and its menu open" width="340"></picture>

<sub>Illustration with sample values.</sub>

It only reads from the keyboard and never changes its settings. It needs no macOS permissions.

## Install

Needs macOS 14 or later and the Swift command line tools.

```sh
make install    # builds, copies to ~/Applications and starts it
```

To have it run when you log in, turn on **Start at Login** in its menu.
`make uninstall` quits and removes it. Turn off **Start at Login** first.

## What it shows

How much the Mac can know depends on how the keyboard is connected.

| | Connection | Meaning |
| --- | --- | --- |
| <picture><source media="(prefers-color-scheme: dark)" srcset="docs/bluetooth-dark.png"><img src="docs/bluetooth-light.png" alt="Keyboard, 79%" height="24"></picture> | Bluetooth | The level of the emptier half |
| <picture><source media="(prefers-color-scheme: dark)" srcset="docs/battery-dark.png"><img src="docs/battery-light.png" alt="Keyboard, L 82%, R 79%" height="24"></picture> | USB | The level of each half |
| <picture><source media="(prefers-color-scheme: dark)" srcset="docs/one-charging-dark.png"><img src="docs/one-charging-light.png" alt="Keyboard, bolt 46%, R 61%" height="24"></picture> | USB | A bolt replaces the letter of a half that charges |
| <picture><source media="(prefers-color-scheme: dark)" srcset="docs/right-off-dark.png"><img src="docs/right-off-light.png" alt="Keyboard, L 82%, R dash" height="24"></picture> | USB | A dash means that half is off or disconnected |
| <picture><source media="(prefers-color-scheme: dark)" srcset="docs/low-dark.png"><img src="docs/low-light.png" alt="Red keyboard, L 34%, red R 12%" height="24"></picture> | Both | Red means 15% or less |
| <picture><source media="(prefers-color-scheme: dark)" srcset="docs/no-reading-dark.png"><img src="docs/no-reading-light.png" alt="Keyboard, dash" height="24"></picture> | None | No reading yet: the keyboard is asleep, off or not connected |

While the keyboard sleeps, the last reading stays. The menu shows when it was taken.

Over Bluetooth, macOS does not say which half is the emptier one, or that a half is off.
Reading both halves that way would need the Input Monitoring permission, so this app does not.

Only one app can use the USB connection. While Bazecor is open, USB readings wait and the last one stays.

## How it works

- `BluetoothKeyboard` takes the level macOS already has. It uses an IOKit function that Apple does not
  document (`IOPSCopyPowerSourcesByType`), so a macOS update may break it.
- `USBKeyboard` speaks Focus, Dygma's own protocol, over the keyboard's serial port. It asks for the
  level and status of each half.
- `Reading` decides which answers to trust: the keyboard can send false values while a half sleeps or wakes.
- `BatteryMonitor` asks every 5 minutes, when the Mac wakes, when the cable is plugged in, and when the
  menu opens.
- `StatusItem` draws the menu bar item and its menu, with pictures from `ItemImage` and `KeyboardIcon`.

`make test` runs the tests. `make icon` redraws the app icon, `AppIcon.icns`, from `KeyboardIcon`.

## License

[MIT](LICENSE)
