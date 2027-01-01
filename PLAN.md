# Ice Suffering Implementation Plan

> **For agentic workers:** execute natively, phase by phase, with superpowers:executing-plans. Tick boxes only after running the check and seeing the result.

**Goal:** A polished 3D endless ice runner for Android and laptop browsers from one Godot 4.8 codebase.

**Architecture:** Gameplay rules live in small, typed, scene-free classes that run the same in the game, in headless tests and in the bot. Scenes only display that state. The rider stays near the origin and pooled 40 m chunks scroll past. Systems talk through signals, and all tuning lives in `.tres` resources.

**Tech stack:** Godot 4.8-stable standard build, typed GDScript, Mobile renderer (Android) and Compatibility renderer (web, single-threaded), Playwright with Chrome for web tests, adb for Android tests.

**Spec:** [docs/SPEC.md](docs/SPEC.md). The spec wins if this plan disagrees with it, except for the commit rule below.

## Global constraints

- Claude never commits or pushes. Each phase ends with a suggested commit message, and the owner commits.
- Pause for feedback after Phase 1 and Phase 5 only.
- Target API 36, 16 KB pages. Debug ABIs: x86_64 + arm64-v8a. Release ABIs: arm64-v8a + armeabi-v7a.
- Release keystore comes only from `GODOT_ANDROID_KEYSTORE_RELEASE_PATH`, `_USER` and `_PASSWORD`.
- Budgets on Medium: < 150 draw calls, < 200,000 visible triangles. APK < 150 MB. Web first load < 40 MB compressed.
- No nodes created or freed during a run. No rigid bodies. Physics interpolation on.
- Every third-party asset is CC0 or clearly commercial-use and is listed in `ASSETS.md`.
- No real-money purchases, ads, login or data collection.
- On the shared PC, use only the emulator whose serial is in `~/ice-suffering-emulator/serial`, always with `adb -s`.

## Decisions

| Topic | Decision | Reason |
|---|---|---|
| Web audio | Pre-made audio files only, layered by volume and pitched with `pitch_scale` | The 4.8 docs say procedural audio and audio effects do not work in single-threaded web exports |
| Fairness speed | Generator spaces actions using the highest speed possible at that distance (base x 1.20 surge x 1.25 ice, capped at 38 m/s) | 0.9 s must hold even if a surge and blue ice overlap |
| Minimum action gap | 0.9 s, which is 34.2 m at 38 m/s | Follows from the cap |
| Randomness | One `RandomNumberGenerator` per concern (track, coins, power-ups), all derived from the run seed | Changing coin rules must not change obstacle layouts |
| Tests | Own headless runner, no addon | Fewer dependencies, and it can be split into parallel processes |
| Long tests | Simulated time with fixed steps, sharded by seed range across processes | Same coverage, shorter wait |
| 30-minute bot | Real time, in the background | Memory and node leaks need the real scene |
| Coin density | About 0.19 coins/m placed | About 2,200 m in 2 minutes at 60% pickup gives about 250 coins |

## File map

| Folder | Files and responsibility |
|---|---|
| `core/` | `boot`, `run_controller.gd` (run state machine), `events.gd` (signal bus), `rng_streams.gd`, `save_store.gd`, `quality.gd` |
| `player/` | `speed_model.gd`, `rider_motion.gd`, `input_reader.gd`, `rider.tscn`, `chase_camera.gd` |
| `track/` | `chunk_layout.gd`, `track_generator.gd`, `fairness_checker.gd`, `chunk_pool.gd`, `area_blender.gd` |
| `obstacles/` | `obstacle_def.gd`, `hit_test.gd`, moving-obstacle scripts, one scene per obstacle |
| `pickups/` | `coin_field.gd`, `magnet.gd`, `power_up_timers.gd` |
| `shop/` | `catalog.gd`, `wallet.gd`, `purchase_service.gd`, `missions.gd` |
| `ui/`, `audio/`, `vfx/` | Screens and theme, music layers and sound pool, shaders and particles |
| `data/` | `tuning.tres`, `chunks/*.tres`, `characters/*.tres`, `rides/*.tres`, `missions/*.tres` |
| `tests/` | `run_tests.gd` plus one `test_*.gd` per rule class |
| `tools/` | Export, serve, browser and emulator scripts (excluded from exports) |

## Review focus

Situations the spec implies but does not list as tests. Each one has a test in the named phase.

1. App killed during a save: the next start loads the backup and loses at most that one save (Phase 3).
2. Double tap on Buy: exactly one purchase and one deduction (Phase 4).
3. Tab hidden or phone locked mid-run: the run pauses, and no distance or timer advances (Phase 2 and 7).
4. Two swipes in one touch, or a second finger: each swipe counts once, with no phantom move (Phase 1).
5. Frame hitch of 250 ms at 38 m/s: the rider cannot pass through an obstacle, because hit tests sweep the travelled distance (Phase 2).

## Change of direction (2026-12-26)

The owner tried the lane build, found it too ordinary, and supplied a screen recording as the reference for feel. This section wins over the spec and over any lane-based item below.

- Free analogue steering on a wide, rolling slope replaces three lanes, lane changes and swipes.
- Hills launch the rider. Target: airborne 20 to 60% of the time, flights under 5.5 s.
- Speed runs from 22 to 32 m/s with a cap of 42 (halved on 2026-12-29, to feel real).
- Art is original: Pip the fox on a wooden sled. No characters, names, layouts or icons from the reference.
- Lighting is computed in shaders, so phones, OpenGL and web match.
- The lane version is deleted. The scene is `core/slope_run.tscn`, for Android and web alike.

### What the game is now (owner's decisions)

- **Loop:** one tap starts a gentle roll that gathers speed by itself (no launch push, by the owner's wish). Speed then never fades: it holds, slowly grows from 22 to 32 m/s (80 to 115 km/h on screen), and hills and pads add to it. Only the brake takes speed away. A run ends only at a tree or a stone, or under an avalanche. Get money, buy, get further.
- **Garage:** 10 rides (sleds, boards, skis) and 11 riders (fox, penguin, bear, panda, bunny, reindeer, owl, snowman, robot, yeti, dragon), bought with collected money, with a question before buying. Each ride has Speed, Glide and Income upgrades with 10 levels.
- **Pushing (2026-12-29):** every rider holds two ice sticks and pushes by itself: hard and often for the first 7 s, then every few seconds, skis about half as often (`player/push_cycle.gd`). For show only. Fine ice powder comes off both sides of the ride and from the sticks (`vfx/snow_spray.gd`). Gravity is 6, so that hills still launch at the lower speed. Pay per 100 m went from 4 to 11, so that new rides take about as long as before.
- **Characters (2026-12-30):** each of the 11 riders is one sculpted skin of 13,000 to 17,000 triangles in `player/models/`, no longer a pile of balls and cones. `tools/bake_characters.sh` makes them again after a change to a colour in `data/catalog.tres` or a shape in `tools/godot/bake_characters.gd`; a new character needs it too. `RigSkin` bends the skin with plain nodes, `Limb` bends elbows and knees so that hands and feet reach a given place, and `Dangle` lets tail, scarf and ears trail behind. Feet stay on the ride, sticks never change their length, and every blend goes through `SoftValue`, so that nothing snaps on landing.
- **Coins:** taken just before contact and pulled into the rider. Jumps also take coins below, and the jetpack pulls them in from 7 m.
- **Smoothness:** `core/quality.gd` aims for the screen's own rate (60, 120, 144 Hz) in small steps, then an even half rate. It keeps the sharpest step that is about as fast as the fastest one, draws every step once while loading (the first change used to freeze a ride for 0.3 s), and gives a better picture back after a clean ride. Browsers give up smooth edges before resolution, the app the other way round. On the web `tools/web/pacer.js` measures the rate and keeps the rhythm. `tools/web/smooth.mjs` lists every stutter and can imitate a phone; `tools/web/cost.mjs` compares what a picture costs.
- **Lag (2026-12-31):** the script work of a picture is what costs time on a phone, not the drawing. So snow powder and smoke are written once per grain and move in the shader (`powder.gdshader`, `dust.gdshader`), `SlopeTerrain.height()` has its waves written out (a test compares it with its parts), a mountain scene moves on a few things per picture (`LifeScene.place_more()`), labels change only with their number, and the avalanche measures only new ground. On the web, `tools/web/fresh.mjs` also switches off the engine's hidden copy of the picture, and stops the export if a new Godot version words that line differently.
- **Control:** measured against the owner's reference recording. The rider stays on the part of the screen that the player steers to, by the owner's wish, up to about a third of the way from the middle to the edge, also on a tall phone (`SlopeCamera.follow`). The camera never puts the rider back in the middle by itself. Small finger movements make small turns (`SteerInput.shape`), turns start softly (`steer_ease`), and snow, ice and air answer almost alike. Only a quick, straight flick or pull does a trick, so a steering thumb never flips by accident. A faint ring shows where straight ahead is.
- **Clearness:** smooth edges, a 512 px ice texture with mipmaps, and haze that starts after about 100 m. Phone and web show the same colours: every shader ends in `SCREEN(...)` from `look.gdshaderinc`. Compare with `tools/preview.sh` and `RENDERER=mobile`.
- **Difficulty:** obstacles start 11 m from the ice and close in until 4.5 km. A test checks that a way of 6 m or more is always free.
- **Crash:** every tree and stone is as solid as it is drawn. It throws the rider off, ends the run, keeps the money, and leads back to the start.
- **Mountains and valleys:** 100 m from valley to top, one every 760 m, up to 29 degrees down and 15 up. The camera tilts with them only a little, so that steep looks steep.
- **Signs:** boards before every ramp, bend and steep valley. No slow motion there, by the owner's wish; only a fall has a short one.
- **Jetpack:** rare, by the owner's wish: the first at 900-1300 m, then one about every 2.6 km. The ride drops away and the rider flies flat like a superhero, one fist ahead. The ride swings back under the feet before landing. 7 s of flight along a trail of 40 coins, with a flock of pink geese.
- **Aeroplane (2026-12-31):** approved by the owner in a playable preview. The first waits at about 2.3 km, then at most one every 2.6 km, only where the ground is even, far from ramps and jetpacks, where strings of lamps or an arch do not hold it down for long, and where the northern lights keep their place. The rider leaps in, the plane runs on its skis, takes off and flies about 11 s along coins. Faster and higher since 2027-01-01, by the owner's wish: 62 m/s and about 42 m up, over the arches, where the ride on the snow does 26 to 34 m/s. 0.8 s of hard steering makes a full roll. The hop button jumps out early. Then a flip, a parachute that steers and dives, and a ring on the snow that is blue where the landing is good. Beside the ice the landing only costs speed. Nothing can end the run until the feet are down. Rules in `player/plane_ride.gd` and `pickups/plane_line.gd`, looks in `player/plane_view.gd`, `player/parachute.gd` and `vfx/plane_smoke.gd`. `tools/bake_plane.sh` makes the models. `tests/flight_flow.gd` flies it in the real scene and looks for jolts.
- **Hot air balloon (2026-12-31):** approved by the owner in a playable preview. A small balloon on a string waits on the path, the first at about 4.2 km on most slopes (8 km or more on some), only where the ground is even and nothing else is going on. It never comes down over a parked aeroplane. Behind a ramp it flies higher, so that the jump leads right to it. Taken, it flies up as a signal, and a big balloon comes down ahead and unrolls a rope ladder. A rider who misses the ladder gets it anyway: the balloon comes over to them. The rider leaps, climbs up with the ride hanging on a rope, and flies about 14 s through the valley along coins, at 42 m/s and 32 to 50 m up (faster and higher since 2027-01-01, by the owner's wish). Left and right steer, holding Up, W or Space (on a phone, a finger pushed up) fires the burner. Then the ladder comes down again, the rider climbs out, lets go (the hop button does it early), turns one flip and lands on the path. Nothing can end the run until the feet are down. Rules in `player/balloon_ride.gd` and `pickups/balloon_line.gd`, looks in `player/balloon_view.gd`, `player/balloon_pose.gd` and `player/rope_ladder.gd`. `tools/bake_balloon.sh` makes the models. `tests/balloon_flow.gd` rides it in the real scene with a sled, a board and skis and looks for jolts.
- **Brake:** hold S or Down on the snow, or pull down and hold on a phone. The ride slows softly to 11 m/s, never stops, and gathers speed again after letting go. In the air the same input is still the front flip and dive; a finger that flipped does not brake on landing.
- **Faster (2026-12-29):** hold W or Up on the snow, or push up and hold on a phone. The rider pushes quickly with the sticks and gains up to 6 m/s (about 20 km/h), which fades after letting go. A short press gives one push. Space hops; in the air Up is still the back flip, and a finger that flipped does not speed up on landing.
- **Rider moments (2026-12-29, `player/rider_moments.gd`):** a sharp turn puts the inner hand on the ice with a fan of powder; puffs of breath, quicker after pushing (not the robot); a jump of 2.2 s or more frosts the screen (`ui/frost_view.gd`); a very hard landing leaves snow on the fur until the rider shakes it off. Frost and shaking rest 30 s. For show only. The owner passed on cracking ice.
- **Flips:** flick up in the air for a back flip, pull down for a front flip. They pay money and give speed. Big jumps flip by themselves for show and pay nothing.

### New interface and features (2026-12-28)

The owner approved a design board, and all of it is built: new screens for start, garage, goals, settings, ride, pause and results, and ten features.

- **Look:** solid snow-white panels, navy ink, and orange buttons like the signs on the slope (`ui/ui_kit.gd`). Sizes are given for a phone that is 390 wide; `UiKit.px` turns them into interface pixels. A laptop shows the same parts in a column on the right.
- **Sound:** `tools/godot/bake_sounds.gd` computes every file in `audio/`. `SoundBox` plays them and lives outside the scene, so the music goes on between rides. Three music layers join in with speed and Rush.
- **Close calls:** less than 1 m from something solid pays 5 coins, times the ride's income.
- **Rush:** flips, close calls and airtime fill a meter. A full one gives 8 s of more speed and double coins (`player/rush.gd`).
- **Best distance:** the golden gate was already there. New are the countdown over the last 500 m and the cheer.
- **Goals:** three at a time out of an endless list, each paid once (`shop/goals.gd`).
- **Magnet and shield:** one of them about every 820 m near the ice. The magnet lasts 10 s, the shield breaks at the first hit (`pickups/powers.gd`).
- **Daily gift:** seven gifts from 40 to 300 coins, one for each day played. A missed day loses nothing.
- **Slope of the week:** the same for everyone from Monday to Sunday (UTC), with its own best.
- **Light:** day, evening, night with northern lights and storm, one after the other every 1,500 m (`track/sky_mood.gd`). `MoodLight` sets it on each material. "global uniform" is not used: the OpenGL renderer loses those for one picture whenever the picture quality changes, which was a black flash.
- **Avalanche:** first at about 2.4 km, then about every 4.6 km, for 28 s, always just after a hill top (`track/avalanche.gd`). On the ice a rider gets away, beside it hardly. It starts with a fright of 2.2 s in slow motion: the camera swings round, the rider hears it, looks back, gets scared and puts the goggles on. Nothing can hit the rider then, and the ride steers itself to the ice. After that the rider is 15% faster until it is over. With "Less motion" the camera stays behind. See `docs/superpowers/specs/2026-12-30-avalanche-design.md`.
- **Life on the mountains:** seven scenes in each round of 1,940 m, on the terrace to both sides, never in a gorge: people who wave and cheer, a camp, penguins, reindeer, polar bears, snow leopards, or two houses (`mountain/`). It stands right beside the valley, so that it is easy to see: 4.5 m beyond the edge at the nearest. The banks push a rider back before 3.6 m, so it can never be hit. The animals notice the rider 3 s before, stare, get scared and run away. The rider waves back at people. The camera never turns to a scene. It stays on the rider all the time, except in the fright of an avalanche and under the northern lights. Only figures in the picture move, and fewer times a second far away. New layouts go into `mountain/life_scenes.gd`.
- **Stretches of the way:** the valley winds with the ice and is 20 m wide to each side. In every round of 1,940 m come a race with fences and pennants, a narrow gorge (14 m) between high rock walls that follow the way (`track/gorge.res`, made by `tools/godot/bake_gorge.gd`) under a rope bridge, a deep forest, and a way with lanterns (`track/route.gd` has the rules, `track/route_view.gd` the things beside the way). Everything on the slope is placed from the middle of the valley, `terrain.path_x()`, and its edge, `Route.width()`. The height of the banks exists twice, in `track/slope_terrain.gd` and `vfx/shaders/snow.gdshader`, and must stay the same; a test compares them. What the rider has passed keeps its size and leaves at the sides, and dissolves if it would come between the camera and the rider (`passed()` in `vfx/shaders/look.gdshaderinc`). Trees and stones on the slope keep to one side for 90 m, then change over, so there is always a way round of more than 6 m.
- **Words on the screen:** only a danger, a new best, and how to flip and brake in the very first run. Places, signs, boosts and flips show by themselves (`ui/ride_hud.gd`).
- **Northern lights:** once in each night, for 5.6 s, on a stretch without ramps, jetpacks, gorges or an avalanche (`track/wonder.gd`). The rider pushes the goggles up, looks at the sky with an open mouth and rides on. The ride steers itself and nothing can hit it. After a second any press goes on at once. See `docs/superpowers/specs/2026-12-30-mountain-life-design.md`.
- **Trees and stones:** snowy spruces and granite stones from `vfx/nature_kit.gd`. The large rocks on the mountains are three outcrops, `track/crag_*.res`, made by `tools/godot/bake_crags.gd`. They face the valley and go down deep into the steep snow; a test checks that none hangs in the air. The blue ice crystals are gone, because nothing like them stands on a real slope.
- **Look of the items (2026-12-31):** the owner chose them from a page with four sets: canvas signs on bamboo and piled stones, feather flags and blown-up arches, a gold coin with a pine tree (also in the menus), a turbine wing as the jetpack, a navy magnet with glowing lines, and a blue shield with a white mountain. `tools/items/models.mjs` builds the shapes and `tools/bake_items.sh` turns them into `items/models/*.res`. All but the coin share `item.gdshader`: UV.x says how much a point shines (above 1.5 it glows at night), UV.y how far it blows in the wind. The number at the best distance stands on a board below the arch.
- **Ghost:** the longest recorded ride on this slope rides along in ice blue, matched by riding time, with a tag for the gap. One for the usual slope and one for the slope of the week, each in a save file of its own (`player/ghost_track.gd`, `player/ghost_view.gd`). A ghost recorded on hills that have changed since is dropped. The first of five features in `docs/superpowers/specs/2026-12-28-five-features-design.md`.
- **Browser sound:** the engine reports the place of every sound 345 times a second, which made slow phones stutter. `tools/web/fresh.mjs` joins those reports after each export.

### Checked on 2026-12-26

- [x] 36 rule tests and a click-through test (buy, cancel, upgrade, launch, tree crash, back to start, pause, save)
- [x] Balance by bot: first run about 1.2 km, first ride after 3 runs. The current numbers are printed by `tools/test.sh`
- [x] Chrome: keyboard, touch, signs, flips, jetpack, save after reload, new version after one reload (`tools/web/fresh.mjs`), falls at a tree and a stone, sky coins, a steady 144 fps on the owner's 144 Hz screen (858 of 863 pictures on time at full resolution)
- [x] Aeroplane in Chrome, wide and upright (`tools/web/slope.mjs`, modes plane and planephone): the whole flight at a steady 60 fps
- [ ] Aeroplane on a real Android phone
- [x] Balloon in Chrome, wide and upright (`tools/web/slope.mjs`, modes balloon and balloonphone): the whole ride at a steady 60 fps
- [ ] Balloon on a real Android phone
- [x] Android emulator, Vulkan and OpenGL: launch, steer, Back button, pause. The jetpack was not reached there
- [ ] Real phone, Firefox, Edge
- [ ] Release files

Phases 2 to 6 below describe the lane game and are kept only as a list of ideas from the spec.

## Phase 0: tools and empty export

- [x] Report on both machines and the emulators
- [x] Godot 4.8-stable installed in user space with checksum verified
- [x] Empty scene exported as a debug APK, running on the emulator, with screenshot and clean logcat
- [x] Empty scene exported to web, running in Chrome, with screenshot and no console errors

## Phase 1: movement, camera, speed

**Produces:**
- `Tuning` (Resource, `data/tuning.tres`): every number from spec sections 3 and 4
- `SpeedModel.step(delta: float) -> float`, `add_patch(kind: StringName) -> void`, `current: float`, `phase: StringName`
- `RiderMotion.push(action: StringName) -> void`, `step(delta: float) -> void`, `lane: int`, `x: float`, `y: float`, `lean: float`, `ducking: bool`
- `InputReader` signal `action(name: StringName)` with `&"left"`, `&"right"`, `&"jump"`, `&"duck"`

**Tests first:**
- [x] Speed is 14 at 0 s, 32 +/- 0.5 at 240 s without modifiers, and never above 38 with every modifier stacked
- [x] Surges start 25 to 35 s apart, last 6 s and are followed by 5 s of calm
- [x] Any speed change takes at least 0.6 s
- [x] Lane change finishes in 0.16 s, airtime is 0.7 s +/- 1 tick, and ducking in the air lands sooner
- [x] An input 0.15 s early is applied, and one 0.20 s early is dropped
- [x] A swipe fires at 6% of screen width before release, and a second finger is ignored

**Then:**
- [x] Grey-box scene: scrolling lane markers, rider capsule with lean, camera FOV 65 to 80, wind lines
- [x] Record a clip on the emulator and in Chrome, review it, fix it
- [ ] **Owner feedback on feel** (paused here)

## Phase 2: endless track

**Produces:**
- `ChunkLayout` (Resource): `area`, `entries: Array[ObstacleEntry]`, `safe_lanes`
- `TrackGenerator.next_chunk(distance: float) -> ChunkLayout`
- `FairnessChecker.has_safe_path(chunks: Array[ChunkLayout], speed: float) -> bool`, a reachability search over lane, time and rider state
- `HitTest.sweep(from_z: float, to_z: float, rider: RiderMotion) -> Hit` with `NONE`, `SIDE` or `FRONT`

**Checks:**
- [ ] 1,000 seeds at 14, 20, 26, 32 and 38 m/s all have a safe path, and a deliberately blocked track is rejected
- [ ] The same seed gives the same track
- [ ] 24 layouts, 6 per area, and area changes about every 800 m
- [ ] Two side hits within 5 s end the run, two 5.1 s apart do not, and a front hit always does
- [ ] Moving obstacles warn at least 1.2 s ahead at every speed
- [ ] Node count is identical after 100 and 1,000 recycled chunks
- [ ] Restart takes under 1 s

## Phase 3: coins, power-ups, save

**Produces:** `PowerUpTimers.activate(id)`, `remaining(id)`, `Magnet.pulls(coin_pos)`, `SaveStore.load_data()`, `SaveStore.save_data(data)`

- [ ] Magnet reaches 12 m ahead in all lanes for 10 s, 20 s at level 5, and a re-pickup resets the timer
- [ ] Shield absorbs one crash within 15 s, double coins last 10 s, and the rocket lasts 6 s and lands on a clear stretch
- [ ] Power-ups come every 20 to 30 s across 1,000 seeds
- [ ] Save recovery from truncated, empty, wrong-version and missing files
- [ ] A bot's average 2-minute run earns 250 +/- 40 coins

## Phase 4: shop and missions

- [ ] 6 characters, 10 rides (4 boards, 3 skis, 3 sleds), 5 upgrade levels per power-up, prices 500 to 20,000
- [ ] Balance never goes negative, a double purchase is refused, and every purchase is saved at once
- [ ] First purchase affordable within 3 average runs
- [ ] 3 active missions, each paid once

## Phase 5: art, animation, sound

- [ ] Models as `.glb` with LODs, characters 8,000 to 15,000 triangles, sources and licences in `ASSETS.md`
- [ ] Ice, snow, aurora and world-bend shaders, Compatibility first
- [ ] Nine blended rider animations, music layers and all listed sounds
- [ ] No grey boxes left, or an exact list of missing models. **Pause for feedback**

## Phase 6: screens

- [ ] All nine screens, one-tap start, one 100-coin revive per run, settings, reduced motion
- [ ] Layout checked at 1080x2400 with a notch, 1280x720, 1920x1080 and 2560x1440
- [ ] First-run tutorial understood within 10 seconds

## Phase 7: performance and full test

- [ ] Emulator script: install, tutorial, all swipes, coins, magnet, crash, revive, buy, equip, pause, Home and return, reopen, airplane mode
- [ ] Web script: keyboard, resize, tab switch, reload with save kept, audio after first input, offline reload
- [ ] 30-minute bot with flat memory and node count
- [ ] Hidden performance overlay and log, plus steps for a 10-minute test on a real phone

## Phase 8: release files

- [ ] Debug APK, signed AAB steps, web folder, README, test report, list of unfinished items
- [ ] `zipalign -c -P 16` passes and native libraries use 16 KB alignment

## Known risks

- Emulators here render in software, so their frame rate says nothing about real phones. Smoothness needs a real device.
- Neither machine has Blender. Phase 5 needs a portable copy in user space or another way to produce rigged `.glb` characters.
- The Gradle build for the AAB probably needs an NDK, which is not installed locally yet.
- On the emulator, `-gpu swiftshader_indirect` cannot link Godot's OpenGL scene shader (limit of 261 fragment uniform vectors). `swangle` can. Very old phones may share that limit, so test one if possible.
