# MicGain

A tiny macOS menu bar app that routes your microphone into [BlackHole](https://existential.audio/blackhole/)
with a volume boost, so meeting apps can use a louder mic without any extra plumbing.

macOS caps input gain at 100%. MicGain sits between your microphone and the app:
it captures the device, applies up to +24 dB (or as little as 0), and writes the
result into BlackHole 2ch, which every app can select as its microphone.

![MicGain menu bar panel](docs/panel.png)

## Requirements

- macOS 13 or later
- [ffmpeg](https://ffmpeg.org) — `brew install ffmpeg`
- [BlackHole 2ch](https://existential.audio/blackhole/) — `brew install --cask blackhole-2ch`

## Build and install

```bash
./build.sh
open ~/Applications/MicGain.app
```

`build.sh` compiles a universal binary (arm64 + x86_64) and assembles
`~/Applications/MicGain.app`. Approve the microphone prompt on first launch.

To start it at login: System Settings → General → Login Items → `+` → `MicGain.app`.

## Usage

Click the menu bar icon:

- **Microphone** — any device with input channels. BlackHole is hidden so the
  pipeline cannot feed back into itself.
- **Gain** — 0–24 dB. Loud speech should peak around −12…−6 dBFS on the meter;
  red means clipping.
- **Start / Stop** — the power state is remembered across launches.
- **Quit** — closes the pipeline and leaves your on/off choice intact.

The chosen microphone is remembered. If it is unplugged, MicGain says so and
waits for it to come back instead of silently switching to another device.
USB devices that re-enumerate with a new UID (moving them to another port) are
matched back by name, as long as that name is unique.

Once the pipeline has started, the resolved BlackHole index is shown next to
the status. It is always asked from ffmpeg itself, never assumed from device
ordering.

## Tests

```bash
swift test
```

Coverage (paths are discovered, so it survives Xcode layout changes):

```bash
swift test --enable-code-coverage
xcrun llvm-cov report \
  "$(find .build -name MicGainCoreTests -type f -perm +111 | head -1)" \
  -instr-profile="$(find .build -name default.profdata | head -1)" \
  -ignore-filename-regex='Tests/|\.build/'
```

## How it works

```
microphone → ffmpeg (volume filter + 100 ms peak meter) → BlackHole 2ch
```

MicGain runs ffmpeg as a child process and manages its lifecycle:

- restarts it when a device disappears or the stream drops
- gives up after 3 fast failures in a row, but a run that stayed up clears the budget
- re-resolves the output index on every start
- kills the child on quit, SIGTERM, SIGINT and SIGHUP

`MicGainCore` holds the logic that has no side effects — argument construction,
device filtering, failure accounting, settings, line splitting — and is what the
tests cover. `Sources/MicGain` is the AppKit/SwiftUI shell and the process glue.

## Limitations

- Depends on ffmpeg and BlackHole; it does not ship an audio driver.
- Fixed 48 kHz output.
- Digital gain lifts the noise floor with the voice; there is no gate or denoiser.
- Ad-hoc signed; macOS may ask for microphone permission again after a rebuild.
- Not sandboxed (it spawns ffmpeg), so it is not Mac App Store eligible —
  distribute it as a direct download.
- The `MicGainCore` test target is not sandboxed and touches CoreAudio, so the
  device tests are integration tests that skip when no devices exist.

## Privacy

No network access, no telemetry, nothing logged to disk. Audio goes from the
chosen input device to BlackHole and nowhere else. The only thing persisted is
the app's own preferences (microphone, gain, on/off).

## Third-party

MicGain's own code is MIT. It drives two external programs that are **not
bundled, linked, or redistributed**:

| Tool | License | Role |
|---|---|---|
| [ffmpeg](https://ffmpeg.org) | GPL or LGPL depending on the build; the Homebrew build enables GPL | capture, gain, peak meter |
| [BlackHole](https://existential.audio/blackhole/) | GPLv3, © Existential Audio Inc. | the virtual audio device |

Both are separate programs or devices invoked at runtime, so their terms do not
apply to MicGain's own source. A package that *bundles* either one would have to
comply with that tool's license instead.

Apple's frameworks (SwiftUI, AppKit, CoreAudio, Combine) come from macOS and are
not redistributed.

## Layout

```
Sources/MicGainCore/   testable logic (no UI)
Sources/MicGain/       menu bar app + ffmpeg process management
Tests/                 XCTest suite for MicGainCore
Info.plist             app bundle metadata
build.sh               compiles and assembles MicGain.app
```

## License

MIT — see [LICENSE](LICENSE). Third-party tools keep their own licenses; see
[Third-party](#third-party).
