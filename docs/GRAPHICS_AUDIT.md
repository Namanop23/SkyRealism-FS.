# Graphics and stability audit (0.6 / 0.7 / 0.7.1)

This file records the technical limits found in the code and the blockers that stop a
full Aerofly FS Global visual overhaul in the current project and build environment.

## What was inspected

- `main.gd`: loads the world, globe, radio and panel at startup in one frame. Camera views
  are fixed positions around the aircraft. Rendering uses the GL Compatibility renderer.
- `world.gd` + `geometry.gd`: the whole scenery is built from vertex-coloured boxes and
  quads generated at runtime and merged into a few meshes (about 160,000 to 230,000
  triangles per frame). There are no textures, no terrain raster, no mesh LODs and no
  occlusion culling.
- `jet.gd`: every aircraft is a procedural loft plus boxes and cylinders. There are no
  image textures, no normal or roughness maps, no cabin mesh and no 3D cockpit shell.
- `panel.gd`: the cockpit is a 2D CanvasLayer drawn over the 3D view. It has no 3D
  geometry or view-dependent lighting.
- `globe.gd`: the Earth is one 72x36 sphere with a public-domain Natural Earth texture.
  Airport markers are one MultiMesh plus labels.
- `radio.gd`: audio dialogue is loaded at startup and ambience loops were synthesized in
  GDScript.

## Root causes of freezing, loading hitches and slowdowns

1. **Monolithic startup.** World geometry (coast, airport, city, gate services), four AI
   aircraft, the globe and the first player aircraft were built synchronously in
   `_ready()` before the first frame. Measured on this desktop: about 420 ms for the world
   alone; a phone CPU is several times slower. On Android this blocks the main thread, can
   show a black or frozen screen and risks an ANR.
2. **Aircraft switching rebuilt meshes.** Changing aircraft or livery freed the model and
   generated a new mesh on the UI thread. Measured: 155 ms for eight switches.
3. **Every-frame globe rendering.** While the map globe was open, its SubViewport
   (600x600 with MSAA 2x, a 2,600-triangle sphere and 3,260 marker instances) re-rendered
   on every frame, even when nobody dragged it.
4. **GDScript audio synthesis at startup.** Five ambience loops and the cabin chime were
   computed sample by sample in GDScript in `_ready()`.
5. **Sky radiance updated every frame.** The procedural sky used REALTIME mode at all
   graphics levels, including low-end settings.
6. **No frame pacing or adaptive resolution.** There was a fixed render scale, no 30 FPS
   option and no feedback from measured frame time.
7. **Blocking cursor in radio.** All dialogue streams were loaded in a synchronous loop.

## What changed in 0.6

- Staged boot: sky, coast, airport, city, ground services, four AI aircraft, globe,
  player aircraft and audio each load in their own frame behind a progress screen.
- Audio dialogue and engine loops load on worker threads. Ambience loops and the chime are
  pregenerated WAV files made by `.github/sound/make_ambience.py`.
- Aircraft meshes stay in a pool. Switching uses a built model, and the other fleet models
  are made in the background while the flight deck is idle.
- The globe renders only when it opens or is dragged.
- Four graphics presets (Low, Medium, High, Ultra) change 3D render scale, MSAA, shadow
  atlas size, shadow distance, sky radiance size and update mode, globe resolution and
  MSAA, camera far distance and the number of visible AI aircraft.
- Adaptive resolution lowers or raises 3D render scale from measured frame time, between
  50% and 100% of the preset scale. A 60 or 30 FPS target can be selected in Pause.
- `tests/perf.gd` measures boot time, stage times, frame times, draw calls, primitives,
  objects and memory per screen, and has a real-time soak mode.

## What changed in 0.7

- Imported two CC0 high-detail CC0 airliner GLBs (narrow-body twinjet, 68,780 triangles; freighter jet, 61,828 triangles) and replaced the procedural `jet.gd` mesh as the primary player and AI aircraft model. The old procedural mesh remains only as a fallback. See `docs/ASSETS.md`.
- Bound the imported pivots to the existing flight state: flaps, ailerons, elevator, rudder, landing gear visibility and navigation light emission.
- Imported eight CC0 airport models (control tower, jet bridge, apron bus, fuel bowser, catering truck, belt loader, pushback tug, ground power unit) and replaced the box-built tower and gate vehicles.
- Added CC0 Poly Haven PBR photo textures to the runway/taxiway shader, apron concrete shader and grass shader.
- Parked display aircraft reduced from 13 to 4 stands to keep the imported models inside the mobile triangle budget.

## What changed in 0.7.1

### Control surfaces

A close-up render review of the imported models (now rendered by `tests/part_check.gd` to `partviews` and copied to `docs/screenshots/parts_*.png`) showed that all four control-surface groups moved the wrong way. Cause: the GLB faces +Z in its own space and `jet.gd` turns it 180 degrees, so the tail is at -Z; a positive X rotation lifts a tail-side trailing edge. Also the node named `aileron-right` sits at asset +X, which is the aircraft's left wing after the turn.

- Flaps: trailing edge was raised; now drops (`rotation.x = -flap_amount * 0.52`).
- Ailerons: signs were swapped left/right; now roll right raises the right-wing aileron and drops the left one.
- Elevator: pull raised the wrong way; now pull raises the trailing edge (`+stick.y * 0.32`).
- Rudder: was driven by stick roll with the wrong sign; now follows the rudder input (`sim.yaw`) plus a small roll contribution and moves the trailing edge to the commanded side.
- Gear: visibility and ground contact were already correct.

Numerical check (`tests/parts.gd`, headless, 0 errors):

| Model | Full flaps TE | Roll right: right / left aileron | Pull elevator TE | Yaw right rudder TE | Gear down lowest point |
| --- | --- | --- | --- | --- | --- |
| A320 / narrow-body | -0.88 m | +0.29 m / -0.31 m | +0.24 m | +0.37 m (right) | 0.00 m, visible |
| 767F / freighter | -1.27 m | +0.42 m / -0.45 m | +0.36 m | +0.53 m (right) | 0.00 m, visible |

Gear legs are hidden when `legs <= 0.045`. The `parts` test also checks the opposite inputs (roll left, push, yaw left).

### Gate ground equipment

The jet bridge asset has its wheels at y = 0 and its cab at its +Z end. The 0.7 placement raised the whole bridge by `door_y - 3.3 m` and stretched it around its centre, so the wheels floated, the terminal end poked into the building and the cab stopped about 27 m short of the aircraft. `world.gd` now keeps the bridge on the ground, anchors the rotunda end at x = -360 m (under the terminal canopy edge) and stretches only the length so the cab meets the forward door `tip_x`. The apron bus and pushback tug already sit with their base at y = 0; the close-up renders confirm their wheels on the concrete. `tests/parts.gd` checks the bridge extends from x = -360.00 m to the door at -299.49 m (A320), with all three assets' lowest vertex at y = 0.000 m.

### OpenGL performance measurement

`tests/perf.gd` with the OpenGL renderer (`--rendering-driver opengl3`), 1544x720, `PROFILE_FRAMES=30`, `SOAK_SECONDS=0`, Mesa llvmpipe software rasteriser. The same test was run on the 0.6 source (procedural aircraft). Averages in ms per frame; draw calls and primitives are from the same frame sample.

| Screen | 0.6 ms / draw / prim | 0.7.0 (4 parked, traffic 2/3/4/4) ms / draw / prim | 0.7.1 (2 parked, traffic 1/2/3/3) ms / draw / prim |
| --- | --- | --- | --- |
| Desk | 340.90 / 104 / 158,719 | 324.46 / 138 / 165,497 | 314.54 / 138 / 165,497 |
| Cruise chase | 584.12 / 146 / 204,877 | 566.21 / 311 / 230,107 | 557.03 / 245 / 211,263 |
| Cockpit | 518.39 / 240 / 181,527 | 517.65 / 430 / 209,795 | 516.69 / 331 / 183,157 |
| Engine view | 265.01 / 115 / 120,667 | 233.72 / 129 / 116,753 | 239.45 / 129 / 116,753 |
| Gate | 557.33 / 202 / 238,051 | 529.27 / 308 / 262,325 | 529.32 / 325 / 260,527 |
| Low preset | 168.74 / 195 / 229,155 | 148.32 / 341 / 229,697 | 144.16 / 275 / 210,853 |
| Medium preset | 174.93 / 154 / 206,553 | 176.35 / 315 / 227,383 | 170.77 / 249 / 208,539 |
| High preset | 580.90 / 151 / 208,941 | 542.36 / 346 / 238,761 | 550.67 / 247 / 212,123 |
| Ultra preset | 718.79 / 153 / 202,661 | 741.66 / 287 / 225,345 | 696.05 / 221 / 208,093 |

Reading the table: llvmpipe is CPU fill-rate bound, so frame time is nearly unchanged (the spread between runs is noise of a few percent). The real cost of the imported models shows in draw calls (+30 to +123 per view because each model uses 11 materials instead of one vertex-colour mesh) and primitives (+2% to +9% in the measured cameras). Reducing parked aircraft from 4 to 2 and traffic from 2/3/4/4 to 1/2/3/3 cut the chase view from 311 to 245 draw calls and 230k to 211k primitives, and the cockpit view from 430 to 331 draw calls and 210k to 183k primitives. CI runs `tests/parts.gd` after the gate test.

Not measured: real phone GPU frame time, heat and battery. Those need a physical device.

## Remaining blockers for Aerofly-level visuals

These are not fixed by code changes in this environment:

- **Cockpit and cabin interiors.** The imported CC0 airliner models are exterior models.
  They include a cockpit window shell and instrument-panel mesh, but no modelled 3D cockpit
  or cabin. The flight instruments are still the 2D panel drawn over the 3D view. No free,
  no-login, directly downloadable airliner cockpit/cabin model was found (Sketchfab needs
  a login; FlightGear aircraft are GPL and in AC3D format that needs a conversion pipeline).
- **Wide-body models.** The CC0 pack has one narrow-body twinjet and one freighter. The
  787, A350, 777, A380 and 767F use the same models scaled to the type's length, so their
  proportions and engine count are not accurate. No free no-login CC0 wide-body or
  four-engine airliner model was found.
- **Satellite imagery and elevation.** Public sources exist (USGS NAIP orthoimagery for the
  USA, EOX Sentinel-2 cloudless 2017 CC BY 4.0 globally, NASA Blue Marble), but the game
  world is a fictional bay with fixed gameplay coordinates. Draping a real orthophoto over
  it would not line up with the coast, airport or city. A photoreal region needs new
  terrain geometry from elevation data, gigabytes of tiles, tile streaming and LOD, and
  licence attribution. That was not produced in this session. The ground now uses CC0 PBR
  grass, asphalt and concrete textures instead.
- **Real airports.** KSFO, KJFK, EGLL and OMDB are still route-planning entries only. The
  flown scenery stays at the fictional Meridian Bay. Real airport layouts would need
  airport data converted to meshes and new collision, gate and approach geometry that
  matches the existing flight model.
- **Renderer limits.** GL Compatibility does not support SSAO, SSR, volumetric fog or
  clustered lights. Moving to the Godot Mobile or Forward+ renderer is needed for those
  effects, and that needs fresh on-device testing and driver checks.
- **Device testing.** No Galaxy S26, Android emulator or GPU profiler is available here.
  Frame times measured in this workspace come from Mesa llvmpipe software OpenGL on a Linux
  VM, so they show relative changes only, not phone FPS, thermal behaviour or ANR safety.

## Suggested order for the real overhaul

1. Pick the Godot Mobile renderer and test on a physical Galaxy S26.
2. Import one licensed high-detail aircraft with PBR textures and a separate 3D cockpit
   scene, then wire the existing flight state to its displays.
3. Build one airport (KSFO) from elevation and orthophoto tiles with mesh LODs and
   chunked streaming.
4. Add tile streaming for terrain and textures, then repeat for KJFK, EGLL and OMDB.
