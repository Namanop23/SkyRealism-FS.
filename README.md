# SkyRealism Bay 0.2

SkyRealism Bay is an original offline flight game built in Godot 4.4.1 for ARM64 Android. It runs in landscape and installs as `org.skyrealism.fs.bay` so it can coexist with the first SkyRealism FS prototype. No sign-in, microphone or network connection is needed to play.

## Flying in Meridian Bay

On the flight deck, tap the arrows to choose an aircraft and an airline. Tap the Start, Weather and Time fields to cycle through the choices. The three starts are Takeoff, Final approach and Cruise. **Start flight** loads the selected combination.

* **Takeoff** starts with engines running. Move the right THR slider up to 100%. At the rotation speed shown on screen, pull down on the left stick. Ease off to level out. Retract the gear and cycle the flaps to 0 during the climb. The RUD buttons steer on the ground.
* **Final approach** starts on the glide path to runway 36 with auto land enabled. You can watch it flare, touch down and stop. Move the stick or throttle to take over. Land inside the runway markings with gear down, wings level and a gentle descent. Use BRAKE and REV for a manual rollout. Your score reflects descent rate, bank and distance from the centreline.
* **Cruise** starts over the water in altitude and heading hold. AP opens the heading, speed, altitude and pitch-trim controls. Hold targets captures your current flight. Auto land requires an airborne, northbound approach from south of the airport. For an easy restart use Pause and Flight deck.
* **MAP** toggles a north-up moving map. Your jet is cyan. Other aircraft are amber. The green guide extends south from runway 36. The readout shows the bearing toward the landing point and distance to the runway threshold. The game ends if you leave the region.
* **SYS** controls the engines while stopped, exterior lights, wipers, brakes, spoilers and flaps. Wipers are visible in cockpit view during rain and storms.
* **ATC** plays spoken pilot requests, replies, weather reports, traffic and go-arounds for Coastal 23. The radio uses offline scripted dialogue, traffic chatter and flight events. There is no live radio, free-form speech recognition or connection to air traffic services.
* Tap the camera name to choose Chase, Cockpit, Left wing, Right wing, Orbit or Fly-by. Drag in Orbit to move the camera. You can also hide the HUD. Tap HUD to restore it.
* Tap weather and time to change conditions. Clear, Clouds, Rain, Storm, Fog and Snow affect wind, turbulence, visibility or braking. Changing weather cycles every 90 seconds. Local time can freeze, run in real time or advance at 60× or 360×.
* Pause to enable tilt steering, toggle hints or mute the audio. Hold the phone at the angle you want to use for level flight as you resume.

## Scope

The 3D setting is a fictional coastal airport with one runway, a terminal, taxiways, parked aircraft, hills, a city, moving vehicles and air traffic. The eight selectable aircraft are original stylized interpretations of the Airbus A320-200, A350-900 and A380-800, and Boeing 737-800, 747-400, 767-300F, 777-300ER and 787-9. There are 19 airline palettes. The paint and fleet pairings are illustrative. Names and trademarks belong to their owners. No affiliation or endorsement is implied.

The point-mass flight model uses approximate mass, wing area, thrust, spool-up, air density, angle of attack, lift, drag, bank, ground friction and wind. Controls include stabilization and game assists. The cockpit uses a shared instrument overlay with live readings. Scenery, traffic, weather and aircraft systems are simplified. For entertainment only. This game is unsuitable for flight training, real navigation or operational decisions.

## Build and verify

Open `project.godot` in Godot 4.4.1 or run the Android APK workflow. The workflow imports the project, runs the flight and control tests, exports and signs the debug build and checks the signature. The **SkyRealism-Android** artifact contains **SkyRealism.apk**. FlightViews holds internal rendering checks. The development branch also tries an Android emulator launch when ARM64 translation is available. CI uses an ephemeral debug key. Builds from different runs may have incompatible update signatures.

```sh
godot --headless --editor --import --path .
godot --headless --path . --script res://tests/physics.gd
godot --headless --path . --script res://tests/controls.gd
godot --headless --path . --script res://tests/preview.gd
```

The physics suite runs 96 scenarios covering takeoff and automated landing for every aircraft in each weather preset. The controls suite sends touch events through the interface and tests a full departure plus a separate landing. Rendering tests exercise the cameras and panels.

## Audio, engine and licenses

Three shared engine loops were cut from real aircraft recordings hosted on Wikimedia Commons. They were downmixed, filtered, resampled, level-adjusted, crossfaded and encoded as Ogg Vorbis. Engine power changes their playback rate and volume. They are mixed at runtime with separate synthesized wind, fan and runway sounds. Reproduction of an individual engine type is approximate.

* `audio/airbus.ogg` uses [Start einer Airbus A320 (Air Berlin)](https://commons.wikimedia.org/wiki/File:Start_einer_Airbus_A320_%28Air_Berlin%29.oga) by Frank Schwichtenberg (Huhu Uet), [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/).
* `audio/boeing.ogg` uses [Boeing 737, stationair, taxiën en vliegen](https://commons.wikimedia.org/wiki/File:Boeing_737,_stationair,_taxi%C3%ABn_en_vliegen_-_SoundCloud_-_Beeld_en_Geluid.ogg) by Beeld en Geluid, [CC BY-SA 3.0](https://creativecommons.org/licenses/by-sa/3.0/). The adapted 737 audio loop is separately distributed under [CC BY-SA 3.0](https://creativecommons.org/licenses/by-sa/3.0/).
* `audio/cargo.ogg` uses [UPS N309UP 767-300ER Takeoff Portland Airport (PDX)](https://commons.wikimedia.org/wiki/File:UPS_N309UP_767-300ER_Takeoff_Portland_Airport_%28PDX%29.ogv) by PDX Aviation - HD(ish) Plane Spotting, [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/).
* Original radio dialogue and altitude callouts were synthesized offline with Piper using [John](https://huggingface.co/rhasspy/piper-voices/tree/main/en/en_US/john/medium) and [LJSpeech](https://huggingface.co/rhasspy/piper-voices/tree/main/en/en_US/ljspeech/medium). No voice model is bundled. See `.github/sound` for the script and processing steps.
* Built with [Godot Engine](https://godotengine.org/license/). [Godot third-party notices](https://github.com/godotengine/godot/blob/4.4.1-stable/COPYRIGHT.txt).

