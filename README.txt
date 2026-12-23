SkyRealism Bay 0.6.0 (versionCode 6) -- current build
SkyRealism-0.5.0.apk (versionCode 5) -- previous build, kept for reference

APK for Android: arm64-v8a and x86_64. Signed with the Android debug key.

New in 0.6.0:
- Staged loading screen. World, globe, aircraft and audio build in separate frames.
- Audio dialogue and engine loops load on worker threads. Ambience loops are pregenerated WAV files.
- Aircraft models stay in a pool. Switching aircraft or livery no longer rebuilds meshes.
- The 3D globe redraws only on open or drag.
- Graphics presets: Low, Medium, High, Ultra. Adaptive resolution on or off. FPS target 60 or 30.
- Performance and soak test: tests/perf.gd.
- Known limits: this is not an Aerofly-level visual overhaul. See docs/GRAPHICS_AUDIT.md on the development branch.

For entertainment only. Not for real navigation or flight training.
