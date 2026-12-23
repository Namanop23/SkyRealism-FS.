# SkyRealism Compare 0.6.1

This branch installs as **SkyRealism Compare** (`org.skyrealism.fs.compare`). It has a separate settings directory and can run alongside the Bay APK. It uses a debug signature for testing. Do not uninstall the existing app to try it.

Start with **Airbus A320-200 → Takeoff → Day**. Tap **Chase → Cockpit**. Drag on the windscreen to look around. Use **Center** to reset, **Zoom** to enlarge the captain’s instruments, and the camera menu to hide the HUD. Pan down and right to see the pedestal. **Engine** is a separate camera. **Gate departure** starts with engines off. The new port-side bridge retracts on pushback.

## What changed

- The playable A320 uses a new indexed airframe with slats, cambered wings, fairings, swept vertical and horizontal tail surfaces and separate flight controls. The sketch of each livery follows the existing airline palette. These are game interpretations.
- All eight aircraft use a shared 3D flight deck with an Airbus-style sidestick or a Boeing-style yoke. Flight, navigation, engine and systems screens share a single render target that sleeps outside the cockpit. The heading, speed and altitude selectors, gear lever, map, systems, lights, beacon, wipers, spoilers, engine and flaps connect to existing game actions. Other switches, keypads and some labels are visual details only.
- All player aircraft use the new turbine assembly, with separate fan, spinner and reverse sleeve. Visible fan blades are replaced by a blurred disc above the transition speed. Five attributed GLB models supply the traffic and parked aircraft.
- Meridian Bay uses an indexed terrain mesh, a scaled elevation sample, textured apron slabs and hillsides, a glazed terminal with a curved roof, and a moving gate bridge. The airport and city remain fictional. Other player airframes still use their existing exterior shells.
- Earlier gameplay, selection menus, aircraft liveries, sound, weather, quality settings and staged loading remain. The original performance audit describes the baseline, not the new branch.

## Reproduction

The source art script is optional. With NumPy and SciPy installed, run `python tools/bake_airframe.py` to rebuild the two original GLBs. Game imports use the checked-in meshes. Details and licenses are in [NOTICE.txt](../assets/NOTICE.txt).

Use Godot 4.4.1. Import once with `godot --headless --editor --import --path .`. Run `godot --headless --path . --script res://tests/graphics.gd` for the model and touch checks, along with the existing physics, controls, gate, perf and preview tests. Run `RUNNER_TEMP=/tmp godot --rendering-method gl_compatibility --path . --script res://tests/compare.gd` with an active display for PNG captures in /tmp/views. GitHub Actions also builds the APK and starts it on an Android emulator.

The six paired captures use the same starts, weather, time of day, High preset, aircraft and camera selections as the baseline at 869df93. The new cockpit uses a revised field of view. Simulation physics are held for repeatable stills. These captures do not measure phone performance.
