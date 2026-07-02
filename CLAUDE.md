# CLAUDE.md

## Commands

```bash
make run      # build debug + kill old instance + launch (use this during dev)
make dev      # build debug only
make release  # build release + create ChickSimHelper-x.x.dmg
make clean    # remove Build/ and *.dmg
```

If `project.pbxproj` is missing: `python3 gen_pbxproj.py` first.

App output: `Build/Products/Debug/ChickSimHelper.app`

## Project structure

```
ChickSimHelper/
├── Models/          Simulator.swift, AndroidDevice.swift
├── Services/
│   ├── SimctlRunner.swift, ADBRunner.swift          runners
│   ├── SimulatorManager.swift                       iOS device list + state
│   ├── AndroidDeviceManager.swift                   Android device list + state
│   ├── ActiveDeviceManager.swift                    platform coordinator
│   ├── DeviceRepository.swift                       protocol (OS boundary)
│   ├── IOSDeviceRepository.swift                    SimulatorManager conformance
│   └── AndroidDeviceRepository.swift                AndroidDeviceManager conformance
├── ViewModels/      One @MainActor ObservableObject per feature
└── Views/           SwiftUI views — read from ViewModel, call vm.action(repo:)
```

## Key rules

**Never use SourceKit errors to judge compilation.** SourceKit reports false cross-file errors. Always run `make dev` or `xcodebuild` to verify.

**DeviceRepository is the OS boundary.** iOS-specific code goes only in `IOSDeviceRepository.swift`. Android-specific code goes only in `AndroidDeviceRepository.swift`. Views and ViewModels never branch on platform to call different device APIs directly.

**Views get the active repo via `active.activeRepository`.** `ActiveDeviceManager` is the platform coordinator injected as `@EnvironmentObject`. It exposes `var activeRepository: any DeviceRepository` for the currently selected platform.

**pbxproj is generated, not hand-edited.** When adding or removing Swift files, update `SOURCES` in `gen_pbxproj.py` and re-run it. Files must live under `ChickSimHelper/Models/`, `ChickSimHelper/Services/`, `ChickSimHelper/ViewModels/`, or `ChickSimHelper/Views/`.

**Non-sandboxed app** — required for `xcrun simctl` and `adb` subprocess calls. Do not enable sandbox.

**Swift 6 / strict concurrency** — all service classes are `@MainActor`. Use `nonisolated(unsafe)` only for thread-safe NSLock-guarded state in background tasks.

## Adding a new feature

1. Add `ChickSimHelper/ViewModels/FeatureViewModel.swift` (`@MainActor final class`)
2. Add `ChickSimHelper/Views/FeatureView.swift`
3. Add entry to `allFeatures` in `ContentView.swift` with `supportedPlatforms`
4. Add `case "feature":` in `ContentView.destination(for:)`
5. If it needs a new device operation: add to `DeviceRepository` protocol with a default `throw DeviceError.notSupported(...)`, then implement in `IOSDeviceRepository.swift` and/or `AndroidDeviceRepository.swift`
6. Register both new files in `gen_pbxproj.py` SOURCES and run `python3 gen_pbxproj.py`
7. Run `make run` to verify build and test

## Warning banners

- Orange warning: emulator-only features on physical Android → check `active.isAndroidPhysical`
- Orange info: Android push / language open-settings behaviour
- Blue info: opens device settings instead of direct change
