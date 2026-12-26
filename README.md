# Feather

A small macOS utility that estimates the weight of an object on a MacBook's built-in Force Touch trackpad. Designed for macOS 14 or newer. The current build targets the Mac it was built on.

## Try it

[Build Feather](#build-and-test), then double-click `dist/Feather.app` or run `open dist/Feather.app` from this folder.

1. Set the Mac on a firm, level surface. Leave the trackpad empty and rest a single fingertip lightly at the edge.
2. Wait for **Place a small object**. Keep the same light contact while gently placing a small, dry object fully on the pad. For metal, use a thin paper barrier and tare with the paper in place.
3. Wait for **Stable reading**. Press **Space** to subtract the current load, or lift your finger first to hold the result.
4. Press **Return** to save a stable or held reading. Clear the pad and press **Space** to weigh again. Use the clock to review or delete saves. The unit switch changes the digital readout and history. The arc always shows grams.

An extra touch or an interruption resets zero. If the reading never settles, start over with a lighter, steadier touch. If measurements drift, compare repeated attempts to a conventional scale.

**Experimental.** Finger pressure can change the estimate. The display ignores net loads under 2 g once settled and caps the working range at 250 g. This is a software choice, not an Apple load rating. Avoid liquids, sharp edges, heavy objects and precision-sensitive uses. The displayed decimals do not indicate accuracy.

## Build and test

Requires Xcode with Swift 6. The app has no external package downloads. Open Package.swift in Xcode or use the command line.

```sh
swift test
Scripts/build.sh
open dist/Feather.app
```

The build script produces a locally ad hoc signed bundle. Quit Feather before rebuilding. No system security setting needs changing. The app runs outside App Sandbox and uses an undocumented framework that could change with macOS updates.

The optional hardware smoke check starts and stops the device twice. It prints whether any contact arrived during each brief listening interval.

```sh
mkdir -p .build
clang -ISources/Trackpad/include Sources/Trackpad/Trackpad.c Scripts/probe.c -framework CoreFoundation -o .build/probe
.build/probe
```

## Privacy and implementation

Feather listens while its scale window is active. It pauses on a held result, minimization, switching away, or opening a sheet. It does not store touch coordinates or raw frames on disk. The unit preference and up to 100 manually saved readings are stored in local user defaults. There is no networking code.

See [investigation notes](NOTES.md) for the source trace, assumptions and verification limits, and [third-party notices](THIRD_PARTY.txt) for attribution.
