# Twist

**English** · [Українська](README.uk.md) · [Polski](README.pl.md)

A macOS menu-bar app that turns the **Żabka Triki** capsule (a BLE controller with a motion sensor) into a remote for your Mac.

![Settings](docs/screenshots/settings.png)
![Live data](docs/screenshots/live.png)

<sub>The app UI is currently in Ukrainian.</sub>

## Download

Get **Twist-<version>.dmg** from [Releases](https://github.com/wayheming/twist/releases/latest), open it and drag **Twist** to **Applications**.

The app is not notarized by Apple, so macOS blocks the first launch: open **System Settings → Privacy & Security** and click **Open Anyway** next to Twist.

Requirements: macOS 15+, **Apple Silicon**, a Żabka Triki capsule.

## Features

- **Rotate or tilt → volume and brightness.** Two channels, each either *always on* or *while the button is held*; while the button is held, an *always on* channel pauses.
- **Brightness of the screen under the mouse**: built-in display natively, external monitors over DDC/CI, software dimming for monitors without DDC.
- **Volume and mute** via CoreAudio, or over DDC to the monitor speakers when audio goes to an HDMI/DisplayPort monitor.
- **Many buttons out of one**: capsule pose (logo up/down, on its side…) × press pattern (click, double, triple, hold, long hold) → mute, microphone, play/pause, tracks, shell command, open app/URL.
- **On-screen popup** for every action, **live charts** of gyro/accel, battery, RSSI, CSV recording of the stream.
- Smooth control: One Euro filter with adjustable smoothing.

## Permissions

- **Bluetooth** — connecting to the capsule (asked on first launch).
- **Accessibility** — only for media keys (play/pause, tracks).

Press the button on the capsule to wake it; Twist connects automatically. Close Żappka meanwhile — the capsule accepts a single connection.

## Build from source

macOS 15+ and Swift 6 (Xcode or Command Line Tools). The Xcode IDE is not needed.

```bash
./scripts/make-dev-cert.sh   # once: a "Twist Dev" certificate for a stable signature
./build.sh                   # → build/Twist.app
open build/Twist.app
swift test                   # logic tests (parser, button, mappers, settings)
./scripts/release.sh         # → build/Twist-<version>.dmg
```

Without the certificate `build.sh` signs ad-hoc, and macOS asks for permissions again after every build.

The capsule photo in the window is a local file `Resources/triki.png` (not in the repo — it is a Żabka image); without it a placeholder is shown.

## Limitations

- Brightness and DDC use private macOS APIs and may break with a system update.
- A monitor with DDC/CI turned off in its own menu gets software dimming only (darker, not brighter).
- The capsule accepts one connection: Żappka and Twist cannot run at the same time.

## Credits

The capsule protocol comes from the reverse-engineering work in [TrikiScope](https://github.com/Maku-hub/TrikiScope) and [TrikiEmu](https://github.com/Maku-hub/TrikiEmu).

---

Unofficial project, not affiliated with Żabka Polska. "Żabka" and "Triki" are their trademarks.
