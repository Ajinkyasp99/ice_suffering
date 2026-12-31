# Ice Suffering: original specification

Saved verbatim from the project brief.

ROLE
You are a senior mobile game developer and technical artist. Build a complete, polished 3D endless runner called ICE SUFFERING, for Android and for laptop web browsers, from one codebase. Work phase by phase. Test each phase before starting the next one.

1. THE GAME
The player rides downhill on ice, on a board, skis or a sled, along an endless three-lane track. They dodge obstacles, collect coins and try to beat their best distance. Coins buy new characters and new rides.
Reference for genre and feel only: Sled Surfers and Subway Surfers. Create original characters, names, levels, UI, icons, music and sounds. Do not copy or imitate their art, characters, logos or layouts.
The feeling to aim for: fast, slippery, smooth, bright and easy to restart.

2. TECH STACK (fixed)
- Godot 4.8 stable, or the newest 4.8.x patch. Standard build, not .NET.
- Typed GDScript only.
- Android: Mobile renderer, with OpenGL fallback.
- Web: Compatibility renderer (WebGL 2), single-threaded export.
- Text formats (.tscn, .tres) so that everything works in Git.
- Use the official Godot 4.8 docs when unsure about an API. Do not guess from Godot 3.

3. CONTROLS
Phone: swipe left or right to change lane, swipe up to jump, swipe down to duck.
Laptop: arrow keys or WASD, Space to jump, Esc or P to pause.
- React as soon as the swipe passes the threshold, not when the finger lifts. Threshold: about 6% of screen width.
- Lane change takes 0.16 s with easing, and the rider leans into the turn.
- Jump airtime is about 0.7 s. Swiping down in the air drops the rider fast.
- Keep one buffered input for 0.15 s, so that a slightly early swipe still counts.

4. SPEED THAT CHANGES BY ITSELF
- Start at 14 m/s and rise smoothly towards 32 m/s over about 4 minutes.
- On top of that, add a rhythm. Every 25 to 35 s, play a surge (20% faster for 6 s), then a calm part (15% slower for 5 s).
- Blue ice patches give 25% more speed for 2 s. Deep snow gives 25% less for 1.5 s.
- Hard cap: 38 m/s. Ease every change over at least 0.6 s. Never jump suddenly.
- Show speed with camera field of view (65 to 80 degrees), wind lines, snow spray and wind sound.
- Put all of these numbers in one resource file, so that they can be tuned without code changes.

5. ENDLESS TRACK
- Build the track from reusable 40 m chunks. Pool them. Do not create or free nodes during a run.
- Keep the rider near the world origin and move the world, to avoid jitter on long runs.
- At least 24 chunk layouts across 4 areas: Frozen Forest, Ice Cave, Snow Village, Aurora Glacier. Change area about every 800 m with a smooth light and fog blend.
- Use a seeded random generator, so that any run can be repeated for debugging.
- Bend the world gently with a vertex shader, so that new chunks appear from below the horizon.

6. OBSTACLES
- Jump over: logs, low ice walls, cracks in the ice.
- Duck under: fallen trees, hanging icicles, rope banners.
- Change lane: rocks, pine trees, snowmen, parked snowploughs.
- Moving: rolling snowballs, sliding ice blocks, a crossing penguin group. Give a clear warning at least 1.2 s before.
- Ramps lead to a high path with extra coins.
- Fairness rule: at least one safe path must always exist, with at least 0.9 s between required actions at the current speed.
- Hitting an obstacle from the side makes the rider stumble. A second stumble within 5 s, or a front hit, ends the run.
- Make collision shapes slightly smaller than the models.

7. COINS AND POWER-UPS
- Place coins in lines, curves and jump arcs that show the safe path.
- Coin pickup: spin, small burst, and a sound that rises in pitch for coins collected in a row.
- COIN MAGNET: pulls in coins from all three lanes, within 12 m ahead, for 10 s. Coins fly to the rider on a smooth curve and speed up as they get close. Show a glow on the rider and a timer ring on screen, which blinks in the last 2 s.
- Shield: absorbs one crash, lasts up to 15 s.
- Double coins: 10 s.
- Rocket board: 6 s of flight above the obstacles through a line of coins. Land in a safe area.
- About one power-up every 20 to 30 s. Picking up the same one again resets its timer.
- The shop sells 5 upgrade levels for each power-up. The magnet goes from 10 s to 20 s.

8. SHOP
- 6 characters and 10 rides (4 boards, 3 pairs of ice skis, 3 sleds). The first of each is free.
- Prices from 500 to 20,000 coins. An average 2-minute run should earn about 250 coins. Balance prices so that the first purchase comes within 3 runs.
- Each ride has its own trail and one small bonus, such as 5% longer magnet or slightly longer jumps. Keep bonuses small.
- Rotating 3D preview with drag to turn. States: locked, affordable, owned, equipped.
- Ask for confirmation before spending coins. Never allow a negative balance or a double purchase.
- Version 1 has no real-money purchases, no ads and no login.

9. SCREENS AND SMOOTH UI
- Screens: loading, home, run HUD, pause, game over, shop, missions, settings, first-run tutorial.
- Home shows the equipped rider live on the ice. One tap starts the run with a camera move and no loading screen.
- HUD: distance, coins, active power-up rings, pause. Nothing else.
- Game over: distance, best, coins counting up, large Play Again button. A new run starts within 1 s.
- Offer one revive per run, for 100 coins.
- 3 missions at a time, such as collecting 200 coins in one run, with coin rewards.
- Settings: music, sound, vibration, graphics (Auto, Low, Medium, High, Ultra), reduced motion, 60 or 120 fps.
- Motion: 150 to 250 ms transitions with easing. Buttons react on press.
- Buttons at least 48 dp. Respect notches and safe areas. The phone is portrait. The web version fills a laptop window from 1280x720 to 2560x1440 with a wider camera, not a stretched phone screen.
- Make an original style: frosted glass panels, deep navy, ice blue, one warm accent colour. Bundle one bold display font and one readable font, both with open licences.

10. HIGH-DEFINITION LOOK
- Stylised, premium 3D with clean shapes and rich lighting. Do not attempt photorealism.
- Ice shader: reflections from a baked cubemap, fresnel edge, cracks with depth, sparkles.
- Snow: soft shading, sparkle, a carved trail behind the ride, spray on turns.
- Falling snow, volumetric-looking light made with cheap meshes, aurora sky, distance fog.
- One directional light with shadows near the rider. Use baked or fake lighting for everything else.
- Rider animation: idle, ride, lean left and right, jump, duck, stumble, crash, celebrate. Blend all of them.
- Models as .glb with LODs. Characters: 8,000 to 15,000 triangles.
- Design the art for the Compatibility renderer first, then add extra effects on phones that support them.
- Assets: make your own, or use only CC0 or clearly commercial-use assets. Record the source and licence of each one in ASSETS.md.
- Do not leave grey boxes in the finished game. If good art is missing, list exactly which models are needed.

11. SOUND
Music that adds layers as speed rises, plus wind, ice carving, coins, power-ups, near misses, crash and UI sounds. Vibrate lightly on coins and more strongly on a crash. On web, start audio only after the first click or key press.

12. PERFORMANCE TARGETS
- Mid-range Android phone: steady 60 fps, with 99% of frames under 20 ms. Allow 120 fps on 120 Hz screens.
- Laptop with integrated graphics: 60 fps at 1080p in Chrome, Edge and Firefox.
- Under 150 draw calls and under 200,000 visible triangles on Medium.
- No visible stutter the first time an effect appears. Prepare shaders and particles on the loading screen.
- Android download under 150 MB. Web first load under 40 MB compressed.
- Auto graphics lowers render scale, shadows and particles when frames get slow. It never changes the gameplay.
- Move the rider by code with simple overlap checks. Do not use rigid-body physics for movement. Enable physics interpolation.

13. CODE STRUCTURE
- Folders: core, player, track, obstacles, pickups, shop, ui, audio, vfx, data, tests.
- Small scripts, signals between systems, and data in resource files. No single giant GameManager.
- Save file with a version number, a backup copy and safe recovery if it is damaged. Save after every purchase and every run.
- Works fully offline and collects no personal data.

14. TESTING ON THE EMULATOR
The Android emulator is on my PC. Connect with: ssh "$EMU_HOST" (the name is in tools/env.local.sh, which is not in git)
If you are already running on that PC, skip SSH.
- First, only look: check the running emulators with "adb devices" and "emulator -list-avds", then CPU type, GPU mode, free disk, JDK and Android SDK. Tell me what you find.
- This PC may be shared. Do not stop, wipe or change emulators, services or files that you did not create. Always use "adb -s <serial>". Ask me before using sudo or installing system packages.
- Build a debug APK for x86_64 and arm64-v8a. Copy it over, then install and launch it with adb.
- Test by script: fresh install, tutorial, swipes in all directions, coins, magnet, crash, revive, purchase, equip, pause, press Home and return, close and reopen, airplane mode.
- Save screenshots and a short screen recording for each phase, copy them back and look at them yourself. Fix anything that looks wrong.
- Read logcat for errors. A phase is not done while there are crashes or script errors.
- If Vulkan does not work on the emulator, test there with the OpenGL renderer and say so.
- Do not use emulator fps as proof of smoothness. Add a hidden performance overlay and log, and tell me how to run a 10-minute test on a real phone.

15. TESTING THE WEB VERSION
- Export the web build, serve it locally and open it in a real browser with Playwright.
- Test keyboard play, window resize, tab switch, page reload with the save kept, and audio start. Check for console errors.
- Set up offline support (PWA) and Brotli or gzip compression.
- Give me one command to play it on my laptop, plus steps to put it online.

16. AUTOMATIC TESTS
- Generate 1,000 tracks from different seeds at every speed level. Prove that each one has a safe path.
- Test coins, prices, purchases, magnet range and time, power-up timers and save recovery.
- Run a 30-minute bot session and confirm that memory and node count stay flat.

17. PHASES (show me proof after each one)
Phase 0: check tools and the emulator, write PLAN.md, export an empty scene to Android and web.
Phase 1: movement, camera and speed with simple shapes. It must feel good before you continue.
Phase 2: endless track, obstacles, crash and restart, fairness test.
Phase 3: coins, magnet, other power-ups, save data.
Phase 4: shop, characters, rides, upgrades, missions.
Phase 5: final art, shaders, effects, animation and sound.
Phase 6: all screens, transitions, tutorial, laptop layout.
Phase 7: performance work, full test on emulator and web, bug fixing.
Phase 8: release files: debug APK, signed AAB steps, web folder, README.
Make a Git commit after each phase. Pause for my feedback after Phase 1 and Phase 5. Otherwise continue.

18. RELEASE RULES
- Target API level 36 and support 16 KB memory pages. Release build: arm64-v8a, plus armeabi-v7a.
- I will create the release keystore and passwords myself. Read them from environment variables. Never print them or commit them.
- Do not publish anything to a store or website without asking me.

19. FINISHED MEANS
- A new player understands the game within 10 seconds and can play for as long as they survive.
- Every item in sections 3 to 9 works on both Android and web.
- All tests pass, with no crashes and no script errors.
- You give me the APK, the web build, screenshots, a test report and an honest list of anything unfinished.
Never say that something works unless you ran it and saw the result.
