# Aeroplane and parachute: implementation plan

**Goal:** a rare aeroplane on the ice. The rider climbs in, takes off, flies, jumps out, and steers a parachute back to the path.

**Look and feel:** the preview page that the owner approved on 2026-12-31 ("implement this i like this"): one wing, red paint, a full
sideways roll after 0.8 s of hard steering, exhaust smoke under the body, and a soft landing off the ice that only slows down.

**Architecture:** the rules are `PlaneRide` (the phases, stepped by `SlopeRider`) and `PlaneLine` (where planes wait), both without nodes.
Views read them. The models come from the preview's own shapes, baked by `tools/bake_plane.sh` into light meshes and one picture.

## Rules that hold everywhere

- Web and Android look the same: every new shader ends in `SCREEN(in_mood(...))`, and every material goes through `MoodLight.add`.
- No announcement text over the ride. The meter at the top shows "Plane" and "Parachute", as it does for the jetpack.
- Nothing can end the run from the seat until 1.5 s after the landing.
- One script write for each grain of smoke. Lines of the parachute move in the shader. No model over 18,000 triangles.
- The jetpack stays as it is. The avalanche waits for a plane that is about to land, and is skipped if that takes over 400 m.

## Steps

1. **Rules.** `player/plane_ride.gd` (BOARD, ROLL, FLY, JUMP, CHUTE, LAND), `pickups/plane_line.gd`, `SlopeTerrain.lie()`,
   `SlopeRider.is_flying()` in place of every `jet_left > 0.0`, sky coins, ghost, avalanche, northern lights, trees, bot.
   Tests in `tests/test_plane.gd`.
2. **Models.** `tools/plane/` draws and builds; `items/models/plane*.res`, `chute*.res`, `items/plane.png`.
3. **Views.** `player/plane_view.gd` with `plane_model.gd`, `parachute.gd`, `vfx/plane_smoke.gd`, `vfx/wing_trails.gd` and their shaders;
   the rider's poses, the camera, shadows and tracks on the snow, powder, meter.
4. **Sound.** An engine loop and the crack of the parachute in `tools/godot/bake_sounds.gd`.
5. **Checks.** All tests, pictures of every phase in both renderers, wide and upright, sled, board and skis, several characters;
   movement from picture to picture; both exports; a ride in Chrome. README, PLAN and ASSETS.

## What could go wrong for a player, each with a test

- Boarding from the air, at the lowest and the highest speed.
- Asking for the jump in the middle of a roll.
- Landing on the upward side of a hill, on a ramp, or beside the ice.
- A plane too close to a ramp, an arch, the rope bridge, a jetpack or trees.
- An avalanche or the northern lights that are due during the flight.
