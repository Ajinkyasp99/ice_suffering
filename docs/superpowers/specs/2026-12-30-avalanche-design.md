# Avalanche: look back, fear, goggles, run

Status: approved by the owner on 2026-12-30, from the [preview](https://claude.ai/artifact/F2kK3yhuxKNN9SToq2aMQd).

## Why

The old avalanche was a row of balls that stayed behind the camera, so players hardly saw it. The owner wants a smooth, believable one, with a rider who notices it, gets scared and then hurries. Ice crystals do not stand on real slopes, so they go. Trees should look like real trees. The sun and the background ahead stay as they are.

## What the player sees

1. A rumble. The ears stand up, time slows a little and the camera swings round to the side.
2. The rider looks back over the shoulder: eyes, head, shoulders. The cloud of snow comes down the slope.
3. Fear: wide eyes, open mouth, flat ears, hands up. A hand pulls the goggles down over the eyes.
4. The camera swings back behind the rider, who pushes hard and rides 15% faster until the avalanche is over.
5. After the escape the goggles go up again.

Every character does this. Pip always wears goggles on the forehead. The others get a pair for the avalanche.

## Rules

- The fright takes 2.2 s of slowed time, about 3 real seconds. During it the ride follows the ice by itself, input does nothing, and the wall keeps its distance.
- Nothing can end the run during the fright and for 0.9 s after it. What the rider touches then bursts into snow.
- An avalanche waits for a way down, with the rider on the snow and no ramp close ahead.
- The wall speeds up together with the rider, so it is as dangerous as before. The speed cap rises by the same share.
- The wall moves by itself, in surges, so the distance changes all the time. It does not stop for a rider who falls: it rolls over them and comes to rest (2026-12-31).
- Between the rock walls of the gorge the sides fall back, and all the snow comes from behind, from wall to wall (2026-12-31).
- Crystals become boulders in the same places, so the slopes keep their layout. Boulders are low enough to jump over.
- "Less motion": the camera stays behind the rider and time does not slow. The rules are the same.

## Approaches

- **Real 3D scene in the game's own view (chosen).** Nothing to load, works with every character and ride.
- A ready-made film clip: heavy to download and only right for one character.
- Only a better cloud, no camera move: cheapest, but the player would still see just the rider's back.

## Limits

Nothing is created during a ride. New things are drawn once while loading. Under 150 draw calls and 200,000 triangles. Web and Android get the same. Claude does not commit.

## Steps

1. Rules: `track/avalanche.gd`, `player/slope_rider.gd`, `core/slope_run.gd`, the test bot. Tests first.
2. Fear timing `player/fright.gd`, face bones in `tools/godot/bake_characters.gd`, `player/goggles.gd`, `player/rider_view.gd`.
3. Camera in `player/slope_camera.gd`.
4. The cloud: `track/avalanche_view.gd`, `vfx/shaders/cloud.gdshader`, picture from `tools/godot/bake_nature.gd`.
5. Trees and stones: `vfx/mesh_kit.gd`, two shaders, `track/scenery.gd`, `track/obstacle_layout.gd`.
6. Check: all tests, pictures of all characters in the web and the Android renderer, frame time, web build and APK.
