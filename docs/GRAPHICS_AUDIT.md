# Graphics and stability audit (0.6)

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

## Remaining blockers for Aerofly-level visuals

These are not fixed by code changes in this environment:

- **Art assets.** Detailed Airbus/Boeing models, high-resolution PBR texture sets,
  3D cockpit shells and liveries need artists or licensed third-party assets. The project
  has no such assets and no budget or download source for them here. Procedural substitutes
  would still be low-poly.
- **Satellite imagery and elevation.** Public sources exist (for example NASA Blue Marble,
  Copernicus DEM, OpenStreetMap data), but a flyable photoreal region needs gigabytes of
  tiles, a tile streaming and LOD system, terrain splatting, and careful licence handling.
  That cannot be produced or verified in this session.
- **Real airports.** KSFO, KJFK, EGLL and OMDB need airport layout data (runways, taxiways,
  buildings) converted to meshes, plus orthophoto ground textures and terminal interiors.
  The current airport data only has runways for the route finder.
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
