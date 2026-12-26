# How the trackpad scale works

## Source investigation

This was a source reconstruction. The complete app and sensor wrapper sources were available, so the REA skill's source workflow applied. No upstream executable was launched or decompiled. The identifiers below refer to pinned source observations and local checks.

| ID | Question | Evidence and conclusion |
| --- | --- | --- |
| S1 | Which path weighs objects? | [TrackWeight ContentView](https://github.com/KrishKrosh/TrackWeight/blob/e322cae241d29afbee2860a6b585e9fe3974bd0c/TrackWeight/ContentView.swift#L9-L39) routes the standard scale separately from the experimental guided view. [ScaleView](https://github.com/KrishKrosh/TrackWeight/blob/e322cae241d29afbee2860a6b585e9fe3974bd0c/TrackWeight/ScaleView.swift#L123-L147) starts listening and binds Space. |
| S2 | How is pressure mapped to a number? | [ScaleViewModel](https://github.com/KrishKrosh/TrackWeight/blob/e322cae241d29afbee2860a6b585e9fe3974bd0c/TrackWeight/ScaleViewModel.swift#L21-L60) takes the first touch's pressure, subtracts a manually captured baseline, clamps to zero and clears on an empty frame. There is no scaling factor in this path. |
| S3 | Where does that field come from? | The [package lock](https://github.com/KrishKrosh/TrackWeight/blob/e322cae241d29afbee2860a6b585e9fe3974bd0c/TrackWeight.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved) pins OpenMultitouchSupport at fb6991f. Its [header](https://github.com/KrishKrosh/OpenMultitouchSupport/blob/fb6991fa1ece8c5faa8eef49190beb2baf071694/Framework/OpenMultitouchSupportXCF/OpenMTInternal.h#L27-L86) implies a 96-byte record with a pressure float at byte 52 under this ABI. [OpenMTManager](https://github.com/KrishKrosh/OpenMultitouchSupport/blob/fb6991fa1ece8c5faa8eef49190beb2baf071694/Framework/OpenMultitouchSupportXCF/OpenMTManager.m#L255-L279) registers a contact callback. [OpenMTTouch](https://github.com/KrishKrosh/OpenMultitouchSupport/blob/fb6991fa1ece8c5faa8eef49190beb2baf071694/Framework/OpenMultitouchSupportXCF/OpenMTTouch.m#L13-L27) and [OMSManager](https://github.com/KrishKrosh/OpenMultitouchSupport/blob/fb6991fa1ece8c5faa8eef49190beb2baf071694/Sources/OpenMultitouchSupport/OMSManager.swift#L105-L125) pass pressure through. This traces source, without verifying the dependency's prebuilt XCFramework. |
| S4 | Does it support weighing without touch? | The [author's tests](https://notes.krishkrosh.com/notes/TrackWeight) describe needing capacitive contact. This path supplies pressure per touch. No reliable finger-free mode was established. |

## Feather's design

Feather supplies its own C reader and Swift measurement logic. The reader dynamically loads the framework, selects a built-in device with a haptic actuator, and retains one latest frame under a lock. A changing session number invalidates the baseline across touches even if the UI misses a lift. Active states 3 and 4 count as contact.

The UI samples at up to 30 Hz. A rolling 650 ms median sets zero after at least 500 ms of light, steady contact. Require ten fresh samples, the latest within 2.5 raw units of the median and at most one outlier. A five-frame median drives the moving display. Losing frames for 350 ms resets measurement. During release a 400 ms grace period preserves the last stable load. These values are tuning choices. Zeroing corrects an offset only. Treating the remaining pressure value as grams follows S2 and the author's experiments.

## Local checks

- **L1, sensor lifecycle** — On this Apple silicon Mac running macOS 26.5.1 the probe found a built-in device and started and stopped twice. No contact arrived during the two short probe windows.
- **L2, native UI** — The packaged app launched and entered the zeroing state during a live check. Unit selection, the instructions and empty history were exercised. No known weight was present.
- **L3, synthetic tests** — Six Swift tests cover baseline subtraction, tare, lift, stale input, isolated noise, multiple contacts, overload, unit formatting and history serialization.
- **Unresolved** — Accuracy, repeatability and compatibility on other machines. For a physical check, independently weigh a light nonmetallic object, then repeat the Feather procedure five times from an empty pad. Compare each held value with the reference. Recheck with a different object before drawing conclusions about scale factor.
