# Kota Senja — Mobile Open-World Game Prototype

A playable Android prototype of an open-world city game in the style of
classic GTA, built with **Godot 4.3.stable** (exact version:
`4.3.stable.official.77dcf97d8`, GL Compatibility renderer). Walk around a
small original city at dusk, get into a car, drive, and complete one timed
delivery mission. This is a learning foundation for a small team to extend —
not a full commercial game. Everything is original: the city, characters
and cars are built from primitives in code; there are **zero third-party
assets** (see [ASSETS.md](ASSETS.md)).

Fully offline: no accounts, no ads, no analytics, no in-app purchases, no
network calls, and the APK requests **no Android permissions at all**
(not even INTERNET).

## What's in the prototype

1. **City block** — 5×5 road grid (roads every 30 m, ~156×156 m playable),
   16 blocks with buildings, sidewalks, trees, lamps, crates, a spawn
   plaza with a fountain, and collision on buildings/props/boundary.
2. **On foot** — walk/run with a touch joystick, limb-swing animation,
   smooth third-person camera you can orbit by dragging the right side of
   the screen.
3. **Driving** — walk up to the blue car, tap **ENTER CAR**, drive with
   GAS / BRAKE-REVERSE buttons + joystick steering, arcade car physics
   (acceleration, braking, reverse, drag, speed-sensitive steering, body
   roll), chase camera that auto-aligns behind the car. Tap **EXIT CAR**
   to step out.
4. **Minimap** — north-up, roads, player arrow, car, pulsing mission target.
5. **Delivery mission** — pick up the package at the green beacon (NW
   intersection), deliver it to the orange beacon (SE intersection),
   3:00 timer, success/fail screens, restart button. On foot or by car.
6. **Ambient life** — 14 pedestrians patrolling sidewalks (they pause at
   corners and stop instead of walking through you) and 6 traffic cars
   driving right-hand-lane loops that brake for obstacles ahead. Paths are
   designed so neither clips through buildings.
7. **HUD** — mission text, countdown timer (turns red under 0:30),
   speed/state indicator, pause menu with controls.
8. **Scripted demo / smoke test** — launching with `--demo` autoplays the
   whole loop (walk → enter → drive → pickup → deliver → exit) through the
   real input paths; `--demo-test` runs it fast and exits 0/1. The
   gameplay video was recorded this way, so what you see is the real game.

## Controls

| Action | Touch | Keyboard (desktop) |
|---|---|---|
| Walk / steer | Left joystick | WASD / arrows |
| Run | RUN button | Shift |
| Enter / exit car | ENTER CAR / EXIT CAR | E |
| Gas / brake-reverse | GAS, BRAKE/REVERSE buttons | W / S |
| Camera orbit | Drag right half of screen | Drag (mouse = touch) |
| Pause | II button | P / Esc |
| Restart mission | Pause/end screen | R |

## Build steps

Requirements: Godot **4.3.stable**, JDK 17, Android SDK (platform-tools,
build-tools 34, platform android-34), Godot 4.3 export templates.

1. Open this folder in Godot 4.3 (`project.godot`). It imports cleanly;
   the main scene is `scenes/main.tscn` and the whole world is built in
   code from `scripts/main.gd`, so there are no fragile binary scenes.
2. In Editor Settings → Export → Android, set the Android SDK path, Java
   SDK path, and a debug keystore (create one with
   `keytool -genkeypair -v -keystore debug.keystore -storepass android -alias androiddebugkey -keypass android -keyalg RSA -keysize 2048 -validity 10000 -dname "CN=Android Debug,O=Android,C=US"`).
3. Project → Export → **Android** preset (already in `export_presets.cfg`:
   package `com.kotasenja.prototype`, arm64-v8a, immersive landscape,
   no permissions) → Export Project → `kota-senja.apk`.
   Headless equivalent:
   `godot --headless --path . --export-debug "Android" ../kota-senja.apk`
4. Install: `adb install kota-senja.apk`, or copy the APK to the phone and
   open it (allow "install from unknown sources" for your file manager).

The submitted APK was built exactly this way from this source tree
(debug-signed, so it installs directly; use a release keystore for a store).

## Performance

- **Target device class:** mid-range Android (2021+, e.g. Snapdragon
  695 / Helio G99 class, 4 GB+ RAM, arm64). Minimum: Android 7.0 (API 24)
  per Godot 4.3's Android template, OpenGL ES 3.0.
- **APK size:** 23.2 MiB (24,356,240 bytes) (arm64-v8a only).
- **Measured FPS:** no physical Android phone was available in the build
  environment, so on-device FPS is **not** claimed. What was measured:
  (a) the automated demo (walk → drive → pickup → deliver → exit) completes
  in 36.5 s of game time with 145 s of mission timer to spare, headless
  logic/physics averaging ~131 fps; (b) rendering the same demo at
  960×540 on a CPU software renderer (Mesa llvmpipe, no GPU) took
  ~99 ms/frame (~10 fps) — a worst-case floor, not a phone figure.
  The scene budget below is sized for 60 fps on the target class.
- **Optimizations used:** GL Compatibility renderer; everything is
  low-poly primitives with flat colours; only 4 shared 128×256 procedural
  facade textures (no texture larger than 256 px, no imported models);
  shared materials; no per-object lights (1 directional + sky ambient);
  2048 directional shadow atlas with 140 m range; distance fog instead of
  far geometry; NPCs/traffic have no physics bodies (path following +
  distance checks); physics at fixed 60 ticks/s; MSAA off; ~200 draw
  calls for the whole city. No occlusion culling is needed at this scale
  (the whole map is one small block); add it if the city grows.

## Code structure (beginner-friendly, one system per file)

```
scenes/main.tscn        empty Node3D; main.gd builds everything
scripts/main.gd         bootstrap, game state, input routing, enter/exit
scripts/city_builder.gd procedural city: roads, blocks, buildings, props
scripts/player.gd       on-foot CharacterBody3D + limb animation
scripts/vehicle.gd      arcade car (bicycle steering model, real collision)
scripts/camera_rig.gd   third-person follow / chase camera + drag orbit
scripts/mission.gd      delivery mission state machine, markers, timer
scripts/npc.gd          pedestrians on sidewalk loops
scripts/traffic.gd      traffic cars on right-hand-lane loops
scripts/hud.gd          mission banner, timer, speed, pause/end screens
scripts/minimap.gd      immediate-mode minimap
scripts/touch_controls.gd virtual joystick + GAS/BRAKE/ENTER/RUN buttons
scripts/mat.gd          primitive-mesh + procedural-texture helpers
scripts/demo_driver.gd  --demo autoplay (video + automated smoke test)
```

**Add a second mission:** copy the pattern in `mission.gd` — move
`PICKUP`/`DROPOFF`, change the texts, or turn the constants into a list of
mission dictionaries and step through it in `tick()` when one finishes.
**Add a second car:** create another `CharacterBody3D` with `vehicle.gd`,
call `setup(colour)`, park it anywhere; it joins the `vehicles` group.
(Enter/exit currently targets the one `car` reference in `main.gd` —
switch that to "nearest vehicle in group" when you add more.)
**Grow the city:** add values to `ROAD_LINES` in `city_builder.gd`
(keep 30 m spacing); blocks, buildings, props and boundary regenerate.

## Known limitations (honest list)

- **Placeholder visuals:** characters/cars/buildings are coloured
  primitives with procedural window textures — readable, not pretty.
- **No audio** at all (no engine, footsteps, or music).
- **Arcade car physics**, not a full vehicle simulation: no suspension,
  drifting, damage, or wheel friction model. It cannot flip.
- Traffic/NPC avoidance is simple stop-if-blocked; they have no collision
  bodies, so a determined player can drive through a pedestrian.
- One car, one mission, one small city block; no saving, settings, or
  day/night cycle. The demo driver is a test tool, not an AI opponent.
- FPS was not measured on a physical phone for this submission (see
  Performance) — the budget above is why it should hold 60 fps on the
  target class, but treat that as an estimate, not a measurement.

## License

MIT — see [LICENSE](LICENSE). By the bounty terms, the winning
submission's code is released under MIT; all code and assets here are
original and licensable that way.
