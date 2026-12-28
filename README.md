# SONORA — Precision Audio Control for macOS

A native SwiftUI / AVFoundation equalizer project for Apple Silicon Macs.

## What is included

- 10-band and 20-band graphic EQ modes
- AVAudioUnitEQ-based real-time equalization
- Adjustable frequency, gain and bandwidth/Q controls for each graphic band
- Bass and treble shelving controls, stereo balance and output dynamics processor/limiter
- 32 built-in presets across General, Music, Jazz, Electronic, Vocals, Cinema, Bass, Vintage and Headphones
- Custom preset save, JSON import and export
- Audio file playback through the EQ
- Live input monitoring through the EQ (requires microphone permission)
- Core Audio input/output device listing and device selection
- FFT spectrum analyzer and output level meter
- Menu bar extra with bypass and output gain controls
- Dark macOS interface designed for Apple Silicon

## Important routing limitation

SONORA is intentionally driver-free. macOS does not expose a general-purpose, driver-free API for a third-party app to intercept and process every other application's system output. This app processes audio routed through its own audio engine: imported audio files and supported live input. It does **not** globally equalize unrelated apps such as Safari, Spotify, Apple Music or system alerts.

## Build

1. On a Mac, install Xcode 15 or later.
2. Open `SONORA.xcodeproj`.
3. Select the **SONORA** scheme and a macOS destination.
4. In Signing & Capabilities, select your own development team if Xcode requests signing.
5. Press **Run**.

Deployment target: macOS 13.0 or later. The app is designed for Apple Silicon (M1/M4); an Intel build is not a target.

## First run

- Choose **Audio File** in the left sidebar and load an audio file to audition the EQ.
- Choose **Live Input** to monitor a microphone or supported input device. macOS will ask for microphone permission.
- Open **Devices** to inspect available Core Audio devices.
- Open **Presets** to select a starting curve.
- Use **Save preset** to store your own settings.

## Notes

This is a source project, not a signed/notarized distributable `.app`. It must be built on macOS with Xcode. The app has not been compiled or hardware-tested in this environment. The initial implementation provides a functional foundation; advanced device routing and long-duration audio validation should be tested on the target Mac before daily use.
