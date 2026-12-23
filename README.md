# SkyRealism Compare 0.6.1

[Comparison controls, models, credits and tests](docs/COMPARISON.md)

This Android preview uses its own package ID, `org.skyrealism.fs.compare`. Choose the A320 and try Cockpit, Engine and Gate departure. The notes below document the original Bay project.

# SkyRealism Bay 0.6

SkyRealism Bay is an original offline flight game built in Godot 4.4.1 for ARM64 and x86-64 Android. It runs in landscape and installs as `org.skyrealism.fs.bay` so it can coexist with the first SkyRealism FS prototype. No sign-in, microphone or network connection is needed to play. Every aircraft and feature is free.

## Flying in Meridian Bay

On the flight deck, tap the arrows to choose an aircraft and an airline. Tap the Start, Weather and Time fields to cycle through the choices. The four starts are Takeoff, Final approach, Cruise and Gate departure. Tap the route line at the lower right to cycle the planned destination shown on the globe. **Locations** opens the airport start chooser with a top-down airport diagram and runway data. **Start flight** loads the selected combination.

* **Gate departure** is the full gate-to-gate flow. The aircraft starts cold and dark at Gate A01. Boarding and baggage loading run with a passenger bus, baggage belt loader with cases, fuel tanker, catering truck and air bridge. Tap **FAST x8** to speed up services or **COMPLETE** to finish at once. When the doors close, tap **PUSHBACK**. The tug pushes the aircraft onto taxiway Alpha. Start the engines with **SYS** during pushback. After pushback, release BRAKE and taxi south on Alpha with the stick or RUD to the hold short line. Tap **REQUEST TAKEOFF**, turn left to line up on runway 36 and take off. After landing and braking to a stop, tap **TAXI TO GATE A01**. The aircraft taxis in, parks at the gate, shuts down and shows the gate-to-gate time and landing score.
* **Takeoff** starts with engines running. Move the right THR slider up to 100%. At the rotation speed shown on screen, pull down on the left stick. Ease off to level out. Retract the gear and cycle the flaps to 0 during the climb. The RUD buttons steer on the ground.
* **Final approach** starts on the glide path to runway 36 with auto land enabled. You can watch it flare, touch down and stop. Move the stick or throttle to take over. Land inside the runway markings with gear down, wings level and a gentle descent. Use BRAKE and REV for a manual rollout. Your score reflects descent rate, bank and distance from the centreline.
* **Cruise** starts over the water in altitude and heading hold. AP opens the heading, speed, altitude and pitch-trim controls. Hold targets captures your current flight. Auto land requires an airborne, northbound approach from south of the airport. For an easy restart use Pause and Flight deck.
* **MAP** toggles a north-up moving map. Your jet is cyan. Other aircraft are amber. The green guide extends south from runway 36. The readout shows the bearing toward the landing point and distance to the runway threshold. Tap **GLOBE** inside the map for an interactive 3D Earth globe with real continents, about 3,260 airport markers from OurAirports open data and great-circle route arcs. Drag the globe to rotate it. **ROUTE** cycles nine featured destinations and shows great-circle distance and estimated flight time for the selected aircraft. **PLAN** returns to the moving map.
* **SEARCH** on the globe opens the airport finder. Type a four-letter ICAO code or part of an airport name with the on-screen keypad, for example KSFO, EGLL or DUBA. Tap a result or OK to plan the route from Meridian Bay to that airport. The planned route updates the globe arc, the map readout, the flight deck route line and the pause panel. The home airport Meridian Bay (SMBY) is a fictional airfield. Real airport data is for route planning, and the flown scenery stays at Meridian Bay.
* **Locations** opens **Choose your starting location**. The left side shows the Meridian Bay airport diagram with runway 36/18, taxiways, apron, terminal, bay and approach path. The right side shows airport data and four start choices: Gate A01 (cold and dark), Runway 36 (ready for takeoff), Final approach (auto land practice) and Cruise. Tap a choice to start the flight there. The same chooser is in the Pause menu.
* **SYS** controls the engines while stopped or during pushback, exterior lights, wipers, brakes, spoilers and flaps. Wipers are visible in cockpit view during rain and storms.
* **ATC** plays spoken pilot requests, replies, weather reports, traffic and go-arounds for Coastal 23. Ground, tower, departure and cabin crew lines are triggered by flight events. The radio uses offline scripted dialogue, traffic chatter and flight events. There is no live radio, free-form speech recognition or connection to air traffic services.
* Tap the camera name to choose Chase, Cockpit, Left wing, Right wing, Orbit or Fly-by. Drag in Orbit to move the camera. You can also hide the HUD. Tap HUD to restore it.
* In Cockpit view the glass instruments are interactive. Tap the mode control panel to open the autopilot, tap the navigation display to toggle the map, tap the engine display to open systems, and tap the gear or flap levers on the centre pedestal. The primary flight display, navigation display and engine display show speed, altitude, attitude, heading, ILS, N1, gear, flaps, gross weight and fuel.
* Tap weather and time to change conditions. Clear, Clouds, Rain, Storm, Fog and Snow affect wind, turbulence, visibility or braking. Changing weather cycles every 90 seconds. Local time can freeze, run in real time or advance at 60× or 360×.
* Pause to change graphics: Low, Medium, High or Ultra preset, Adaptive resolution on or off, FPS target 60 or 30, plus tilt steering, hints, sound, weather and time, start location, help and credits.
* Hold the phone at the angle you want to use for level flight as you resume.

## Scope and graphics

The 3D setting is a fictional coastal airport with one runway, a terminal, taxiways, an animated ground services stand, parked aircraft, hills, a city with high-rise blocks and low-rise housing districts, moving vehicles and air traffic. The eight selectable aircraft are original interpretations of the Airbus A320-200, A350-900 and A380-800, and Boeing 737-800, 747-400, 767-300F, 777-300ER and 787-9. Dimensions, mass, wing area, thrust and cruise speed are approximate real values. There are 19 airline palettes. The paint and fleet pairings are illustrative. Names and trademarks belong to their owners. No affiliation or endorsement is implied.

Aircraft use smooth lofted fuselages and engine nacelles, clearcoat paint, a 36-blade fan with spinner spiral and motion blur disc, translating thrust reverser sleeves and rolling wheels. Lighting uses a procedural sky with wispy high cloud and a lower cumulus cloud layer, sun and moon, realtime shadows, sky reflections, fog, wet tarmac, snow, city window lights at night and a cabin/cockpit lighting model. High is the default graphics preset. Low, Medium, High and Ultra change 3D render scale (0.58 to 1.00), MSAA, shadow atlas size and distance, sky radiance size and update mode, globe resolution and MSAA, camera far distance and AI traffic count. Adaptive resolution lowers the 3D render scale from measured frame time and raises it again when frames are fast. The FPS target can be set to 60 or 30. No on-device profiling session was run for this report; phone FPS and thermal behaviour are not measured. See [docs/GRAPHICS_AUDIT.md](docs/GRAPHICS_AUDIT.md) for the remaining visual limits and blockers.

## Loading and stability (0.6)

The first frame builds the world in stages behind a progress screen: sky and light, coast, airport, city, ground services, four AI aircraft, the globe, the player aircraft and audio. Each stage runs in its own frame, so the screen stays responsive and no single frame builds the whole world. Dialogue and engine sounds load on worker threads. The ambience loops and cabin chime are pregenerated WAV files, so no audio is synthesized in GDScript at startup. Aircraft models stay in a pool: switching aircraft or livery reuses a built model, and the other fleet models are built one per frame while the flight deck is idle. The globe SubViewport renders only when it opens or is dragged, never every frame while idle. Pause stops flight processing and audio. These changes target the main-thread stalls found in the 0.5 code; they are tested on desktop and under software OpenGL only, not on a phone, so stability on a Galaxy S26 is not confirmed.

The point-mass flight model uses approximate mass, wing area, thrust, spool-up, air density, angle of attack, lift, drag, bank, ground friction and wind. Controls include stabilization and game assists. Glide slope, localizer and auto land are simplified. Scenery, traffic, weather, ground services and aircraft systems are simplified. For entertainment only. This game is unsuitable for flight training, real navigation or operational decisions.

## Build and verify

Open `project.godot` in Godot 4.4.1 or run the Android APK workflow. The workflow imports the project, runs the flight, control and gate tests, exports and signs the debug build and checks the signature. The **SkyRealism-Android** artifact contains **SkyRealism.apk**. FlightViews holds internal rendering checks. The development branch also tries an Android emulator launch on a fresh test device. CI uses an ephemeral debug key. Builds from different runs may have incompatible update signatures.

```sh
godot --headless --editor --import --path .
godot --headless --path . --script res://tests/physics.gd
godot --headless --path . --script res://tests/controls.gd
godot --headless --path . --script res://tests/gate.gd
godot --headless --path . --script res://tests/preview.gd
```

The physics suite runs 96 scenarios covering takeoff and automated landing for every aircraft in each weather preset. The controls suite sends touch events through the interface and tests a full departure plus a separate landing. The gate suite covers staged loading, boarding, baggage, pushback, engine start, taxi to hold short, clearance, departure, taxi in, gate arrival, the globe map, on-demand globe redraw, ICAO airport search, the starting location chooser, cockpit controls, the four graphics presets, adaptive resolution and the 60/30 FPS target. `tests/perf.gd` prints boot time, stage times, frame times, draw calls, primitives, objects and memory per screen. Set `PROFILE_FRAMES` to choose the sample length. Set `SOAK_SECONDS` to run a real-time gate-to-gate soak that cycles gate services, pushback, taxi, takeoff, cruise, auto land and aircraft changes. Rendering tests exercise the cameras and panels.

```sh
SOAK_SECONDS=1800 godot --headless --path . --script res://tests/perf.gd
```

## Audio, engine and licenses

Three shared engine loops were cut from real aircraft recordings hosted on Wikimedia Commons. They were downmixed, filtered, resampled, level-adjusted, crossfaded and encoded as Ogg Vorbis. Engine power changes their playback rate and volume. They are mixed at runtime with separate synthesized wind, fan whine, runway rumble, rain and cabin chime sounds. Reproduction of an individual engine type is approximate.

* `audio/airbus.ogg` uses [Start einer Airbus A320 (Air Berlin)](https://commons.wikimedia.org/wiki/File:Start_einer_Airbus_A320_%28Air_Berlin%29.oga) by Frank Schwichtenberg (Huhu Uet), [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/).
* `audio/boeing.ogg` uses [Boeing 737, stationair, taxiën en vliegen](https://commons.wikimedia.org/wiki/File:Boeing_737,_stationair,_taxi%C3%ABn_en_vliegen_-_SoundCloud_-_Beeld_en_Geluid.ogg) by Beeld en Geluid, [CC BY-SA 3.0](https://creativecommons.org/licenses/by-sa/3.0/). The adapted 737 audio loop is separately distributed under [CC BY-SA 3.0](https://creativecommons.org/licenses/by-sa/3.0/).
* `audio/cargo.ogg` uses [UPS N309UP 767-300ER Takeoff Portland Airport (PDX)](https://commons.wikimedia.org/wiki/File:UPS_N309UP_767-300ER_Takeoff_Portland_Airport_%28PDX%29.ogv) by PDX Aviation - HD(ish) Plane Spotting, [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/).
* Original radio, ground and cabin dialogue and altitude callouts were synthesized offline with Piper using [John](https://huggingface.co/rhasspy/piper-voices/tree/main/en/en_US/john/medium) and [LJSpeech](https://huggingface.co/rhasspy/piper-voices/tree/main/en/en_US/ljspeech/medium). No voice model is bundled. See `.github/sound` for the script and processing steps.
* `audio/amb_0.wav` to `audio/amb_4.wav` and `audio/chime.wav` are original synthesized waveforms generated by `.github/sound/make_ambience.py`.
* `assets/earth_map.png` is an original rendering of [Natural Earth](https://www.naturalearthdata.com/) 1:110m land and lake data. Natural Earth data is public domain.
* `assets/airports.json` is built by `.github/data/build_airports.py` from [OurAirports](https://ourairports.com/data/) open data. OurAirports data is public domain (CC0). It contains ICAO code, name, position, elevation, city and open runways for about 3,260 large and medium airports.
* Built with [Godot Engine](https://godotengine.org/license/). [Godot third-party notices](https://github.com/godotengine/godot/blob/4.4.1-stable/COPYRIGHT.txt).
