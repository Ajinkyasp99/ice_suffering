# Mountain life Implementation Plan

**Goal:** People, animals, a camp, houses and a northern lights moment on the mountains beside the slope.

**Architecture:** `mountain/life_line.gd` decides where scenes are (pure rules). `mountain/life_view.gd` keeps one pooled set of nodes per kind and moves it forward. Figures are `RigSkin`s that are posed by code from the seconds until the rider arrives. `track/wonder.gd` holds the rules of the northern lights moment, `player/gaze.gd` what the rider does in it.

**Tech stack:** Godot 4.8, typed GDScript, shaders for Mobile and Compatibility. Node only for the sculpting tool.

**Spec:** `docs/superpowers/specs/2026-12-30-mountain-life-design.md`

## Global constraints

- Nothing nearer than 34 m from the middle. No commits. Uncommitted work of the avalanche session is kept.
- Terrain formula is the same in `track/slope_terrain.gd` and `vfx/shaders/snow.gdshader`.
- Tests in `tests/test_mountain.gd`, run with `tools/test.sh`.

## Review focus

- A new run after a night, or a long run: scenes keep coming and stay above the snow.
- The avalanche starts near the night: no wonder during it, and none within its reach.
- A phone held upright: scenes can be seen, the rider stays on the screen.
- A slow device: drawing stays inside the limits.
- Any character and any ride: the goggles moment works, not only for Pip.

## Tasks

- [ ] **1. Terrace.** `SlopeTerrain.TERRACE_FROM = 29.0`, `terrace(out, distance)`; same in the snow shader. Tests: unchanged for |x| <= 28, about 5 m higher at |x| = 38 than before, rider still cannot pass 32 m, shader and script constants agree.
- [ ] **2. Models.** `tools/sculpt/{sculpt,bake}.mjs`, `tools/godot/bake_life.gd` write `mountain/models/*.res` (`CharacterMesh` with lower levels of detail). Checked by a turntable picture.
- [ ] **3. Rules for scenes.** `LifeLine.spot(n) -> Spot {kind, distance, side}`, `LifeLine.blocks(x, distance) -> bool`. Tests: same seed gives the same places, spacing 150-230 m, each kind in every seven, clear of arches.
- [ ] **4. Figures.** `Critter.act` timeline, `Penguin`, `Deer`, `Beast`, `Spectator`. Tests: over a whole pass at 20-45 m/s no figure comes nearer than 34 m, all finite, they flee before the rider is there.
- [ ] **5. View.** `LifeView` with pool, soft shadows, smoke, breath and fire. Trees keep clear through `Scenery`. Pictures of each kind, upright and wide.
- [ ] **6. Wonder.** `Wonder.step(delta, rider, avalanche)`, `Gaze`, camera, sky. Tests: once a night, never with an avalanche, flight or ramp, press ends it, nothing hits the rider meanwhile.
- [ ] **7. Rider waves back** near people.
- [ ] **8. Merge** onto the newest shared folder; all tests, web build, frame times, APK, emulator.
