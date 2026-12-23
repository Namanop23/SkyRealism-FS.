# Third-party assets (0.7)

All assets in the game are free to use. No Aerofly, Microsoft Flight Simulator or other commercial assets are used. No asset needs an account or API key.

## Aircraft (CC0 1.0 Universal)

Source: 3dassets.dev, pack **Aircraft Fleet and Airfield** (https://3dassets.dev/packs/aircraft-fleet-and-airfield). Licence: CC0 1.0, no attribution required. The asset pages state the models are AI-generated (contributor-reported model: claude-opus-5) and are original generic designs with no manufacturer marks.

| File in project | Asset page | Source file | Triangles | Use in game |
|---|---|---|---|---|
| `assets/aircraft/narrowbody.glb` | https://3dassets.dev/assets/aircraft-fleet-and-airfield-narrowbody-twinjet-bfa4cd93 | https://cdn.3dassets.dev/assets/32591/v1/model.glb | 68,780 | A320, 737-800, 787-9, A350-900, 777-300ER, A380-800 |
| `assets/aircraft/freighter.glb` | https://3dassets.dev/assets/aircraft-fleet-and-airfield-freighter-conversion-6c986288 | https://cdn.3dassets.dev/assets/32593/v1/model.glb | 61,828 | 767-300F, 747-400 |

Each model has a 68k/62k-triangle exterior with 11 PBR materials, named pivots for flaps, ailerons, elevator, rudder, landing gear and doors, and navigation/strobe lights. It has no sculpted cockpit interior, cabin or texture maps.

## Airport models (CC0 1.0 Universal)

| File in project | Source | Pack | Triangles | Replaces |
|---|---|---|---|---|
| `assets/airport/tower.glb` | https://3dassets.dev/assets/airport-terminal-and-ground-operations-control-tower-a2c4e9cd | Airport Terminal and Ground Operations | 1,440 | Box-stack control tower |
| `assets/airport/jetbridge.glb` | https://3dassets.dev/assets/airport-terminal-and-ground-operations-jet-bridge-9e1c1891 | Airport Terminal and Ground Operations | 1,516 | Box jet bridge |
| `assets/airport/apronbus.glb` | https://3dassets.dev/assets/airport-terminal-and-ground-operations-apron-bus-81db436a | Airport Terminal and Ground Operations | 2,016 | Box passenger bus |
| `assets/airport/fuelbowser.glb` | https://3dassets.dev/assets/airport-terminal-and-ground-operations-fuel-bowser-f9e4337c | Airport Terminal and Ground Operations | 2,496 | Box fuel tanker |
| `assets/airport/catering.glb` | https://3dassets.dev/assets/airport-terminal-and-ground-operations-catering-truck-5050d392 | Airport Terminal and Ground Operations | 1,848 | Box catering truck |
| `assets/airport/beltloader.glb` | https://3dassets.dev/assets/airport-terminal-and-ground-operations-belt-loader-7a07005e | Airport Terminal and Ground Operations | 1,648 | Box belt loader |
| `assets/airport/pushbacktug.glb` | https://3dassets.dev/assets/airport-terminal-and-ground-operations-pushback-tug-92c14e4b | Airport Terminal and Ground Operations | 1,320 | Box pushback tug |
| `assets/airport/gpu.glb` | https://3dassets.dev/assets/airport-terminal-and-ground-operations-ground-power-un-296561a2 | Airport Terminal and Ground Operations | 948 | (available, not yet placed) |

## Textures (CC0 1.0 Universal)

Source: Poly Haven (https://polyhaven.com/license). All are 1K JPG maps downloaded from `dl.polyhaven.org`.

| Files in `assets/textures/` | Asset page | Use |
|---|---|---|
| `asphalt_04_diff_1k.jpg`, `asphalt_04_arm_1k.jpg` | https://polyhaven.com/a/asphalt_04 | Runway and taxiway surface (`tarmac.gdshader`) |
| `concrete_diff_1k.jpg`, `concrete_arm_1k.jpg` | https://polyhaven.com/a/concrete | Apron and taxiway concrete (`ground.gdshader`) |
| `aerial_grass_rock_diff_1k.jpg`, `aerial_grass_rock_arm_1k.jpg` | https://polyhaven.com/a/aerial_grass_rock | Grass fields (`grass.gdshader`) |

Normal maps are stored beside them for future use but are not sampled yet, because the generated ground meshes have no tangents.

## Existing data (unchanged)

* Earth map: Natural Earth 1:110m, public domain (naturalearthdata.com).
* Airport list: OurAirports open data, public domain (ourairports.com).

## Import and optimisation steps

1. `python3 .github/tools/glb_dequantize.py in.glb out.glb` converts the source `KHR_mesh_quantization` integer attributes to float32 (Godot 4.4.1 cannot import that extension) and drops unused buffers. This shrinks each airliner to about 4 MB.
2. `jet.gd` instantiates the imported `.glb`, scales it to each type's length in `FLEET`, turns it nose-forward, shifts it so the wheels touch the same ground point as before, maps material roles (`shell`, `concrete`, `trim`, `accent`, `glass`, `instr`, navigation lights) to the existing airline palette, and binds the named pivot nodes to flap, aileron, elevator, rudder and gear animation.
3. `world.gd` (`place_asset`) loads each airport model, measures its bounding box, scales it to the target real size and puts its base on the ground at the same position as the replaced box model.
4. Player aircraft keep full detail. Parked aircraft are limited to four stands and AI traffic uses the quality preset's traffic count, to bound triangle count on phones.
