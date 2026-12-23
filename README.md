# SkyRealism Apron 0.10.0

An offline Android flight game built on the Motion branch of SkyRealism 0.9.0 in Godot 4.4.1. All eight aircraft, routes and camera modes are free. The app runs in landscape on ARM64 and x86-64. This build has a separate Android ID, `org.skyrealism.fs.bay.apron`. It starts with fresh settings. You can keep your previous installation.

## What changed

* The aircraft have smooth fuselage sections, fitted cockpit glazing, curved doors and cabin windows, reshaped fins, swept airfoils and wing tips. The original engine mix and fan motion from Motion are retained.
* The cockpit now includes two pilot positions, a centre pedestal, adjustable viewing direction, moving pilot controls and instrument lighting. Drag in an empty area of the cockpit to look around. Use **Recenter** to look forward. Tap a live display to enlarge it and tap again to return.
* Updated apron lighting, jet bridge, fuel and baggage equipment, structural trusses, safety markings, weathered pavement and contact shadows surround the aircraft. The terrain and skies are generated on the device.
* In **Gate to gate**, leave **Ground time** at **1×** for extended service and staggered engine starts. For the A320, ground service takes about 19 minutes 29 seconds. **Finish service** completes the current load or unload without advancing the rest of the clock. **Quick** uses the shorter ground timings. Neither option compresses the distance flown.

## Try the engines

1. Choose an aircraft, airline and time of day. Tap **Engine test** on the flight deck. The brakes hold the aircraft in place.
2. Tap **Start engines**. Watch the starter increase core speed (N2), followed by fan speed (N1). The engines start in sequence. Use **Switch engine** to inspect a different intake. Drag across the engine to change the angle.
3. Select **Full thrust** or move **THR**. Switch between **Intake**, **Exhaust** and **Cockpit** to compare the sound. Tap **Idle**, then **Shut down** and wait for the fans to stop.
4. **Take off** releases the brakes and returns to Chase once the engines are ready. **Flight deck** exits the test. During flight, tap the camera name and choose **Intake** or **Exhaust** at any time.

The fan, spinner, live engine gauges and mix use the same shaft simulation. Low speeds show twisted individual blades. At higher speeds an averaged rotating surface and shutter-integrated spiral reduce strobing. Staggered starts, coast-down, moving reverse sleeves, model-specific pitch, sound attenuation through the cockpit walls and Doppler shifts in stationary cameras are simulated. Engine test and Quick mode use shortened startup times. Profiles and RPM are illustrative, not aircraft specifications.

## Your first gate flight

1. On the flight deck, choose a plane and an airline. Tap **Gate to gate** for Newark to JFK. Tap the route again for Philadelphia. **Quick flight** returns to the original menu.
2. Tap **Start at gate**. Use the highlighted action in the upper right to turn on the battery and start the APU. The same controls are available through the camera menu under **Console**.
3. Watch the **Ramp** and **Cabin** cameras during boarding. When the doors close, request **Push back**. Start the engines after the tug stops, then choose **Taxi to runway**. Taxi is assisted and takes a few minutes. The 767F and UPS flights carry freight.
4. At lineup, tap **Fly route** for assisted takeoff, cruise and landing. For a manual takeoff, release BRAKE and advance the throttle. Moving the stick or throttle takes over from route assist. MAP shows route progress and coordinates.
5. Once stopped at the destination, tap **Taxi to gate**. Wait for docking, switch off engines and power, then watch unloading and see your landing score.

Tap the camera name to change views. The 3D cockpit and console include live attitude, navigation and engine displays. Tap a knob to increase the value or drag up and down to adjust. Drag a throttle handle to change thrust. The engines use a common thrust setting. The pilot controls follow the touch stick. **Balanced**, **High detail** and **Battery saver** on the quick flight menu change render resolution, shadow settings or the frame cap. Actual performance depends on the device.

## Flying in Meridian Bay

On the flight deck, tap the arrows to choose an aircraft and an airline. Tap the Start, Weather and Time fields to cycle through the choices. The three quick starts are Takeoff, Final approach and Cruise. **Start flight** loads the selected combination.

* **Takeoff** starts with engines running. Move the right THR slider up to 100%. At the rotation speed shown on screen, pull down on the left stick. Ease off to level out. Retract the gear and cycle the flaps to 0 during the climb. The RUD buttons steer on the ground.
* **Final approach** starts on the glide path to runway 36 with auto land enabled. You can watch it flare, touch down and stop. Move the stick or throttle to take over. Land inside the runway markings with gear down, wings level and a gentle descent. Use BRAKE and REV for a manual rollout. Your score reflects descent rate, bank and distance from the centreline.
* **Cruise** starts over the water in altitude and heading hold. AP opens the heading, speed, altitude and pitch-trim controls. Hold targets captures your current flight. Auto land requires an airborne, northbound approach from south of the airport. For an easy restart use Pause and Flight deck.
* **MAP** toggles a north-up moving map. Your jet is cyan. Other aircraft are amber. The green guide extends south from runway 36. The readout shows the bearing toward the landing point and distance to the runway threshold. The game ends if you leave the region.
* **SYS** controls the engines while stopped, exterior lights, wipers, brakes, spoilers and flaps. Wipers are visible in cockpit view during rain and storms.
* **ATC** plays spoken pilot requests, replies, weather reports, traffic and go-arounds for Coastal 23. The radio uses offline scripted dialogue, traffic chatter and flight events. There is no live radio, free-form speech recognition or connection to air traffic services.
* Tap the camera name to choose Chase, Cockpit, Left wing, Right wing, Orbit, Fly-by, Cabin, Ramp, Console, Tower, Intake or Exhaust. Drag in Orbit to move the camera. You can also hide the HUD. Tap HUD to restore it.
* Tap weather and time to change conditions. Clear, Clouds, Rain, Storm, Fog and Snow affect wind, turbulence, visibility or braking. Changing weather cycles every 90 seconds. Local time can freeze, run in real time or advance at 60× or 360×.
* Pause to enable tilt steering, toggle hints or mute the audio. Hold the phone at the angle you want to use for level flight as you resume.

## Scope

The 3D setting is a fictional coastal airport with one runway, a terminal, taxiways, parked aircraft, hills, a city, moving vehicles and air traffic. The eight selectable aircraft are original stylized interpretations of the Airbus A320-200, A350-900 and A380-800, and Boeing 737-800, 747-400, 767-300F, 777-300ER and 787-9. There are 19 airline palettes. The paint and fleet pairings are illustrative. Names and trademarks belong to their owners. No affiliation or endorsement is implied.

The point-mass flight model uses approximate mass, wing area, thrust, spool-up, air density, angle of attack, lift, drag, bank, ground friction and wind. Controls include stabilization and game assists. The cockpit uses shared Airbus and Boeing layouts with model-specific geometry, palette and engine count. Some panel details are decorative. Scenery, traffic, weather, boarding and aircraft systems are simplified.

Gate flights use great-circle distances between published airport reference points at [Newark](https://www.airnav.com/airport/KEWR), [JFK](https://www.airnav.com/airport/KJFK) and [Philadelphia](https://www.airnav.com/airport/PHL). The local runway axis follows the route. Airport layouts use a common fictional runway and terminal, and en-route land is procedural. The elapsed flight depends on simulated speed and wind. Service durations are estimates based on passenger count, baggage, fuel and crew capacity. In 1× mode they advance with the simulation clock. Pausing the game pauses the simulation. The clock rate changes the sun and sky independently of the physics. For entertainment only. This game is unsuitable for flight training, real navigation or operational decisions.

### Scale and references

The simulation uses metres, seconds and kilograms. The common playable runway is 3,300 m long and the parallel taxiway is 32 m wide. Direction, terminal placement, obstacles, flight paths and procedures are designed for gameplay. Actual airline schedules will differ.

The overall dimensions use approximate manufacturer figures. Individual components and configurations are interpreted for the game. Reference material includes Airbus documents for the [A320](https://www.airbus.com/sites/default/files/2023-05/Airbus-techdata-AC-A320_0523.pdf#page=44), [A350](https://www.aircraft.airbus.com/sites/g/files/jlcbta126/files/2021-08/airbus-fast62-october2018.pdf#page=37) and [A380](https://www.aircraft.airbus.com/sites/default/files/2025-12/AC_A380_20251201.pdf#page=34) and Boeing information on the [737](https://www.boeing.com/Commercial/737ng), [747](https://www.boeing.com/content/dam/boeing/boeingdotcom/company/about_bca/startup/pdf/historical/747-400-passenger.pdf#page=3), [767F](https://www.boeing.com/Commercial/freighters), [777](https://www.boeing.com/Commercial/777) and [787](https://www.boeing.com/Commercial/787).

## Build and verify

Open `project.godot` in Godot 4.4.1 or use the Android APK workflow on `feature/skyrealism-apron`. The workflow imports and tests the game, exports a debug APK and verifies its signature before the Android emulator check. The **SkyRealism-Android** artifact contains **SkyRealism.apk**. **FlightViews** and **TurbineMovie** contain game renders. CI uses temporary debug keys. Future builds with a different key cannot replace this installation in place. A local export can use your own stable signing key. Never commit a private signing key.

```sh
godot --headless --editor --import --path .
godot --headless --path . --script res://tests/physics.gd
godot --headless --path . --script res://tests/scale.gd
godot --headless --path . --script res://tests/route.gd
GATE_TIMING=1 godot --headless --path . --script res://tests/route.gd
godot --headless --path . --script res://tests/controls.gd
godot --headless --path . --script res://tests/engines.gd
godot --headless --path . --script res://tests/motion.gd
godot --headless --path . --script res://tests/preview.gd
```

The physics suite runs 96 scenarios covering takeoff and automated landing for every aircraft in each weather preset. The controls suite sends touch events through the interface and tests a full departure plus a separate landing. The scale tests measure the main meshes against their configured dimensions and check the clock, loading, weight, fuel, pushback and engine start. The route suite checks 16 complete assisted journeys in each ground timing mode, including stops, terrain clearance, distance continuity, arrival and shutdown. The engine suite checks spool timing, camera selection, audio changes, shutdown, reverse and touchdown for each aircraft. Rendering tests exercise the cameras and panels. Run the tests with a clean user data directory.

## Audio, engine and licenses

Three shared engine loops were cut from real aircraft recordings hosted on Wikimedia Commons. They were downmixed, filtered, resampled, level-adjusted, crossfaded and encoded as Ogg Vorbis. These recordings provide a subdued field layer. Eleven original sounds in `audio/plant` were synthesized using `.github/sound/powerplant.py`. Separate intake, core, blade passage, exhaust, fan harmonics, cabin, wind, wheel, ignition and touchdown layers respond to the selected aircraft, view and flight conditions. Reproduction of an individual engine type is approximate.

* `audio/airbus.ogg` uses [Start einer Airbus A320 (Air Berlin)](https://commons.wikimedia.org/wiki/File:Start_einer_Airbus_A320_%28Air_Berlin%29.oga) by Frank Schwichtenberg (Huhu Uet), [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/).
* `audio/boeing.ogg` uses [Boeing 737, stationair, taxiën en vliegen](https://commons.wikimedia.org/wiki/File:Boeing_737,_stationair,_taxi%C3%ABn_en_vliegen_-_SoundCloud_-_Beeld_en_Geluid.ogg) by Beeld en Geluid, [CC BY-SA 3.0](https://creativecommons.org/licenses/by-sa/3.0/). The adapted 737 audio loop is separately distributed under [CC BY-SA 3.0](https://creativecommons.org/licenses/by-sa/3.0/).
* `audio/cargo.ogg` uses [UPS N309UP 767-300ER Takeoff Portland Airport (PDX)](https://commons.wikimedia.org/wiki/File:UPS_N309UP_767-300ER_Takeoff_Portland_Airport_%28PDX%29.ogv) by PDX Aviation - HD(ish) Plane Spotting, [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/).
* Original radio dialogue and altitude callouts were synthesized offline with Piper using [John](https://huggingface.co/rhasspy/piper-voices/tree/main/en/en_US/john/medium) and [LJSpeech](https://huggingface.co/rhasspy/piper-voices/tree/main/en/en_US/ljspeech/medium). No voice model is bundled. See `.github/sound` for the script and processing steps.
* The additional cabin, ground and freight announcements are original scripts synthesized offline using the slt and rms voices in [CMU Flite](http://www.festvox.org/flite/).
* Built with [Godot Engine](https://godotengine.org/license/). [Godot third-party notices](https://github.com/godotengine/godot/blob/4.4.1-stable/COPYRIGHT.txt).

