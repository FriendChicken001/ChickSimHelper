# CLAUDE.md

## Build

```bash
python3 gen_pbxproj.py   # must run after adding/removing Swift files
xcodebuild -scheme ChickSimHelper -configuration Debug build
```

App output: `Build/Products/Debug/ChickSimHelper.app`

To launch: `pkill -x ChickSimHelper; open Build/Products/Debug/ChickSimHelper.app`

## Project structure

```
ChickSimHelper/
├── Models/          Simulator.swift, AndroidDevice.swift
├── Services/        Runners, managers, DeviceRepository protocol + conformances
├── ViewModels/      One ObservableObject ViewModel per feature
└── Views/           SwiftUI views — read from ViewModel, call vm.action(repo:)
```

## Key rules

**Never use SourceKit errors to judge compilation.** SourceKit reports cross-file type errors that don't exist at build time. Always run `xcodebuild` to verify.

**DeviceRepository is the OS boundary.** iOS-specific code goes in `IOSDeviceRepository.swift` (extension on `SimulatorManager`). Android-specific code goes in `AndroidDeviceRepository.swift` (extension on `AndroidDeviceManager`). Views and ViewModels never branch on platform to call different device APIs.

**Views get the active repo via `active.activeRepository`.** `ActiveDeviceManager` is the platform coordinator injected as `@EnvironmentObject`. Call `active.activeRepository` to get an `any DeviceRepository` for the selected platform.

**pbxproj is generated, not hand-edited.** When adding or removing Swift files, update `SOURCES` in `gen_pbxproj.py` and re-run it. File must be at the correct path under `ChickSimHelper/Models/`, `ChickSimHelper/Services/`, `ChickSimHelper/ViewModels/`, or `ChickSimHelper/Views/`.

**Non-sandboxed app** — required for `xcrun simctl` and `adb` subprocess calls. Do not enable sandbox.

**Swift 6 / strict concurrency** — all service classes are `@MainActor`. Use `nonisolated(unsafe)` only for thread-safe NSLock-guarded state in background tasks.

## Adding a new feature

1. Add a ViewModel to `ChickSimHelper/ViewModels/FeatureViewModel.swift`
2. Add a View to `ChickSimHelper/Views/FeatureView.swift`
3. Add the feature to `allFeatures` in `ContentView.swift` with `supportedPlatforms`
4. Add a `case "feature":` in `ContentView.destination(for:)`
5. If the feature needs a new device operation, add it to `DeviceRepository` protocol with a default `throw DeviceError.notSupported(...)` implementation, then implement it in `IOSDeviceRepository.swift` and/or `AndroidDeviceRepository.swift`
6. Register both new files in `gen_pbxproj.py` SOURCES and re-run

## Warning banners

- Orange warning: emulator-only features on physical Android → check `active.isAndroidPhysical`
- Orange info: Android push/language differences
- Blue info: opens device settings instead of direct change
