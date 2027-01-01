<div align="center">

<a href="https://ajinkyasp99.github.io/ice_suffering/"><img src="ui/logo.svg" alt="Ice Suffering" width="340"></a>

**Grab a sled, find the ice, and stay ahead of the mountain.**

An endless 3D downhill ride for the browser and Android, made with Godot.

[![Web build](https://github.com/Ajinkyasp99/ice_suffering/actions/workflows/deploy-web.yml/badge.svg)](https://github.com/Ajinkyasp99/ice_suffering/actions/workflows/deploy-web.yml)
[![Godot 4.8](https://img.shields.io/badge/Godot-4.8-478CBF?logo=godotengine&logoColor=white)](https://godotengine.org)
[![Licence: all rights reserved](https://img.shields.io/badge/licence-all%20rights%20reserved-0E2A56)](LICENSE)

### [▶ Play it in your browser](https://ajinkyasp99.github.io/ice_suffering/)

Free, with no account, no ads and nothing to install.

</div>

<table>
  <tr>
    <td align="center" width="33%"><img src="docs/images/start.jpg" alt="Start screen: Pip the fox on a wooden sled, above a large Ride button"><br><b>One tap and you ride</b></td>
    <td align="center" width="33%"><img src="docs/images/gorge.jpg" alt="A flip on a sled in a narrow gorge, under a rope bridge"><br><b>Flip through the gorge</b></td>
    <td align="center" width="33%"><img src="docs/images/jetpack.jpg" alt="Ember the dragon flies with a jetpack along a trail of coins"><br><b>Fly for the coins</b></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/images/avalanche.jpg" alt="Pip looks back, frightened, with an avalanche 52 metres behind"><br><b>Outrun the avalanche</b></td>
    <td align="center"><img src="docs/images/northern-lights.jpg" alt="Yuki the yeti on a board under green northern lights"><br><b>Ride under northern lights</b></td>
    <td align="center"><img src="docs/images/garage.jpg" alt="The garage, with rides to buy and their speed, glide and income"><br><b>Fill your garage</b></td>
  </tr>
</table>

## The game

Steer freely down a wide, rolling slope. Speed builds by itself, and hills throw you into the air. Trees and stones end
the run, but you always keep your coins.

- **Tricks and Rush:** flips, close calls and airtime fill a meter. A full one gives 8 seconds of extra speed and double coins.
- **A slope that changes:** gorges, deep forest, race tracks and lantern trails, by day, evening, night and storm.
- **A living mountain:** people wave from the sides, and reindeer, penguins, polar bears and snow leopards run from you.
- **Help on the way:** a jetpack, a coin magnet, and a shield that takes one hit.
- **An aeroplane:** climb in, take off, roll over in the air, then jump out and steer your parachute back to the ice.
- **A hot air balloon:** catch its rope ladder, climb into the basket and drift over the valley, then climb down and jump back onto the path.
- **Reasons to come back:** goals, a daily gift, a new slope every week, and the ghost of your best run to race.
- **Garage:** 10 sleds, boards and skis to collect. Upgrade the speed, glide and income of each one.

### Meet the riders

<img src="docs/images/riders.png" alt="The 11 riders: Pip the fox, Waddle the penguin, Bruno the bear, Bao the panda, Mochi the bunny, Holly the reindeer, Olive the owl, Flurry the snowman, Bolt the robot, Yuki the yeti and Ember the dragon">

## Controls

| Action | Keyboard | Touch |
|---|---|---|
| Start | <kbd>Space</kbd> or <kbd>Enter</kbd> | Tap **Ride** |
| Steer | <kbd>A</kbd> <kbd>D</kbd> or <kbd>←</kbd> <kbd>→</kbd> | Drag left or right |
| Hop | <kbd>Space</kbd> | Flick up |
| Go faster | Hold <kbd>W</kbd> or <kbd>↑</kbd> | Push up and hold |
| Slow down | Hold <kbd>S</kbd> or <kbd>↓</kbd> | Pull down and hold |
| Back flip, in the air | <kbd>W</kbd>, <kbd>↑</kbd> or <kbd>Space</kbd> | Flick up |
| Front flip, in the air | <kbd>S</kbd> or <kbd>↓</kbd> | Pull down |
| Pause | <kbd>Esc</kbd> or <kbd>P</kbd> | Pause button |

Settings has a **Less motion** switch, which calms the camera and turns off automatic flips.

## For developers

You need [Godot 4.8](https://godotengine.org/download) (the standard build). Open `project.godot` in the editor and press
<kbd>F5</kbd> to play.

The scripts in `tools/` are written for Bash. Tell them where Godot is, then test, build and serve the web version:

```bash
export GODOT=/path/to/godot

tools/test.sh                # all rule tests, a click-through test and a flight
tools/export.sh web          # web build in build/web
node tools/web/serve.mjs     # play it at http://localhost:8060
```

- **Web:** needs Node.js and Godot's 4.8 export templates.
- **Android:** `tools/export.sh android` makes a debug APK in `build/android`. It also needs the Android SDK, set up in
  Godot's editor settings. There is no Android release yet.
- **Publishing:** every push to `main` builds the web version and puts it on GitHub Pages.

<details>
<summary><b>Where things are</b></summary>

| Folder | What is in it |
|---|---|
| `core/` | The run itself, saving, settings and picture quality |
| `player/` | Steering, movement, flips, camera and the characters |
| `track/` | Terrain, route, obstacles, avalanche and light |
| `mountain/` | People, animals and houses beside the slope |
| `pickups/`, `items/` | Coins, jetpack, aeroplane, balloon, magnet and shield, and their models |
| `shop/` | Money, upgrades, goals and gifts |
| `ui/`, `audio/`, `vfx/` | Screens, sound, shaders and effects |
| `data/` | Tuning numbers and the list of rides and riders |
| `tests/` | Rule tests, the click-through test and the bot |
| `tools/` | Export, preview, model and browser scripts |

</details>

More to read: [PLAN.md](PLAN.md) has the current design decisions, [ASSETS.md](ASSETS.md) the source of every asset, and
[SECURITY.md](SECURITY.md) how to report a security problem.

## Licence

Copyright © 2026 [Ajinkya](https://github.com/Ajinkyasp99). **All rights reserved.** You are welcome to play the game and
read the code, but this is not open source: please ask before you use any part of it. The full terms are in
[LICENSE](LICENSE). The Godot Engine and the Fredoka font keep their own licences.
