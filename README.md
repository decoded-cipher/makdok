<p align="center">
  <img src="assets/icon.svg" width="128" alt="Makdok icon">
</p>

<h1 align="center">Makdok</h1>

<p align="center">
  A lightweight Mac menu bar app that shows network speed, CPU, memory, disk and chip temperature at a glance.
</p>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="assets/tray-dark.png">
    <img src="assets/tray-light.png" width="480" alt="Makdok in the menu bar: upload and download speed, CPU, memory, disk and chip temperature">
  </picture>
</p>

| App size | CPU | Memory | Power | Dependencies | Network calls |
|:---:|:---:|:---:|:---:|:---:|:---:|
| under 200 KB | about 0.25% of one core | 11 to 16 MB | 0.2 mW | 0 | 0 |

Measured on an M4 Pro with a refresh every second. You can [measure it yourself](#measure-it-yourself).

- **Everything in one place.** Five readings in two short rows, in light and dark mode.
- **Private by design.** The macOS App Sandbox blocks it from using the network. No analytics, no update checks, no
  account.
- **Nothing extra.** It uses only what comes with macOS. Around 900 lines of Swift and C, so you can read all of it
  before you run it.
- **Rests when you do.** It stops completely while the screen is off, the Mac is asleep or another user is active.

## Install

You need a Mac with Apple silicon and macOS 14 or later.

```sh
brew install decoded-cipher/tap/makdok
makdok
```

Homebrew builds the app on your Mac in about a minute, and `makdok` opens it. To start it with your Mac, click the
readings and turn on **Launch at Login**.

To update, run `brew upgrade makdok`, then quit Makdok from its menu and run `makdok` again.

<details>
<summary>Build it yourself instead</summary>

This needs Xcode 16 or later, or its command line tools.

```sh
git clone https://github.com/decoded-cipher/makdok.git
cd makdok
./scripts/build-app.sh
cp -R dist/Makdok.app /Applications/
open /Applications/Makdok.app
```

</details>

## The readings

| Reading | Meaning | Updates |
|---|---|---|
| ↑ ↓ | Upload and download speed over Wi-Fi and Ethernet | Every refresh |
| CPU | How busy the processor is, across all cores | Every refresh |
| MEM | Memory in use, leaving out file caches and other memory macOS can drop at any time | Every refresh |
| SSD | How full the startup disk is, counting space macOS can clear when needed as free | Every 5 minutes |
| TEM | Average of the chip's own temperature sensors | Every 5 seconds |

Click the readings for more:

- Memory used, free disk space, the hottest chip sensor and the battery temperature
- A refresh rate of 1, 2 or 5 seconds
- Launch at Login
- A shortcut to Activity Monitor

## How it stays light

- It redraws only when a number you can see has changed.
- It reads the kernel's own counters directly, without starting other programs.
- Slow checks run rarely: temperature every 5 seconds and disk space every 5 minutes.
- The details in the menu are prepared only when you open it.

## Measure it yourself

The repo includes a small command that shows what any running app costs, using the kernel's own counters. Run this
in a clone of the repo to watch Makdok for a minute:

```sh
swift run -c release measure 60 Makdok
```

To see what Makdok is allowed to do, list its permissions. The App Sandbox is the only entry:

```sh
codesign -d --entitlements - "$(brew --prefix makdok)/Makdok.app"
```

## Development

```sh
swift test                                        # run the tests
./scripts/build-app.sh --zip                      # build the app and a zip of it
dist/Makdok.app/Contents/MacOS/Makdok --print 10  # print readings for 10 seconds
```

| Folder | Contents |
|---|---|
| `Sources/MakdokCore` | The readings, the timer and the text formatting |
| `Sources/Makdok` | The menu bar item and its menu |
| `Sources/CSystem` | A small C wrapper for the kernel's network counters |
| `tools/measure` | The measuring command |

To share a build with others, set `SIGN_IDENTITY` to an Apple Developer ID when you run the build script, then have
Apple notarize the app.

## Uninstall

Turn off **Launch at Login**, quit Makdok and run `brew uninstall makdok`. If you built it yourself, delete it from
Applications instead. Its settings are in
`~/Library/Containers/io.github.decoded-cipher.makdok`, which you can delete in Finder.
