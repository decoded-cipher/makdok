# Makdok

A lightweight Mac menu bar app that shows network speed, CPU, memory, disk and chip temperature.

```
↑ 12K/s   29%   75%   79%   58°C
↓ 47K/s   CPU   MEM   SSD   TEM
```

- **Light.** It uses under 0.3% of one CPU core, 0.2 mW of power and about 12 MB of memory, measured on an M4 Pro
  with a refresh every second.
- **Zero network calls.** It runs in the macOS App Sandbox without permission to use the network, so it can't send
  anything anywhere. No analytics, no update checks, no account.
- **Quiet.** It stops reading while the screen is off, the Mac is asleep or another user is active.
- **Zero dependencies.** It uses only what comes with macOS. The whole app is under 200 KB, from around 900 lines of
  Swift and C, so you can read all of it before you run it.

## Requirements

- A Mac with Apple silicon and macOS 14 or later. So far it has only been tested on an M4 Pro with macOS 15.
- Xcode 16 or later, to build it.

## Install

There's no download yet, so build it from source:

```sh
git clone https://github.com/decoded-cipher/makdok.git
cd makdok
./scripts/build-app.sh
cp -R dist/Makdok.app /Applications/
open /Applications/Makdok.app
```

To start it with your Mac, click the readings and turn on **Launch at Login**. Do this after copying the app to
Applications, so macOS opens the right copy.

## What the numbers mean

| Reading | Meaning | Updates |
|---|---|---|
| ↑ ↓ | Upload and download speed over Wi-Fi and Ethernet, including traffic on your local network. VPN traffic is counted once. | Every refresh |
| CPU | Share of all cores that is busy | Every refresh |
| MEM | Memory in use, leaving out file caches and other memory macOS can drop at any time | Every refresh |
| SSD | Share of the startup disk that is used. Space macOS can clear when needed counts as free, so this can be lower than what `df` shows. | Every 5 minutes |
| TEM | Average of the chip's temperature sensors | Every 5 seconds |

`--` means the reading isn't available.

Click the readings for the memory and disk amounts, the hottest chip sensor and the battery temperature. The same
menu sets the refresh rate to 1, 2 or 5 seconds.

## Known limits

- Apple has no public API for the chip sensors, so a macOS update could remove the TEM reading. The others would
  keep working.
- The arrows shift sideways when a speed gets longer or shorter.
- If the menu bar is full, macOS hides items that don't fit. On Macs with a notch this happens sooner.

## Development

```sh
swift test                                        # run the tests
./scripts/build-app.sh --zip                      # build the app and a zip of it
dist/Makdok.app/Contents/MacOS/Makdok --print 10  # print readings for 10 seconds
swift run -c release measure 60 Makdok            # measure the running app for a minute
```

| Folder | Contents |
|---|---|
| `Sources/MakdokCore` | The readings, the timer and the text formatting |
| `Sources/Makdok` | The menu bar item and its menu |
| `Sources/CSystem` | A small C wrapper for the kernel's network counters |
| `tools/measure` | A command that shows the CPU, energy and memory any running app uses |

The build is signed for your own Mac only. To share it, set `SIGN_IDENTITY` to an Apple Developer ID when you run
the build script, then have Apple notarize the app.

## Uninstall

Turn off **Launch at Login**, quit Makdok and delete it from Applications. Its settings are in
`~/Library/Containers/io.github.decoded-cipher.makdok`, which you can delete in Finder.

## License

[MIT](LICENSE)
