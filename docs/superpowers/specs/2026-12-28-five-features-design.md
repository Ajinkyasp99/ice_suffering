# Five features: ghost, combos, second chance, talents, places

Status: waiting for the owner's approval. Nothing is built yet.

## Why

The ride feels good, but rewards slow down as players improve. The test bot gets the first two rides after one run each and the last one after 50 more, on a slope that is always the same. These five features put something to chase inside every run: a rival, a risk, a rescue, a choice of rider, and somewhere new to reach.

The owner chose the features and this order.

**Goals**
- A player who falls has a clear reason to press "Ride again".
- Web and Android get every feature at the same time.
- Each feature is finished, tested and playable before the next one starts.

**Not included:** real money, ads, login, servers, online leaderboards, countdowns that rush a decision, slow motion, new controls.

**It has failed if** the ride stutters, the screen gets crowded, or old saves lose anything.

## Limits that apply to all five

- Rules go in small classes without nodes, so the game, the tests and the bot share them. Views only draw.
- Nothing is created or freed during a ride. Anything new is drawn once while loading.
- Budgets stay: under 150 draw calls and 200,000 triangles on Medium.
- The usual slope and the slope of the week keep their hills, trees and coins, so best distances stay fair.
- Old saves load unchanged. New save fields are checked like the existing ones.
- Claude does not commit. Each feature ends with a suggested commit message.

## 1. Race the ghost of your best run

**What the player sees:** an ice-blue copy of the rider and ride from the best run, on the same slope. A small tag says "Ghost 14 m ahead" or "Ghost 8 m behind". Where the best run ended, the ghost falls and the golden gate stands, as now.

**Rules**
- The ghost is matched by riding time: after 20 seconds it is where the best run was after 20 seconds. Passing it means "faster than my best", and passing the gate still means "further than my best".
- The place is saved 10 times a second and drawn smoothly in between. Flips and jetpack flights are saved too.
- The usual slope has one ghost and the slope of the week has its own, which is dropped when the week changes.
- An old save has a best distance but no ghost. The longest recorded run becomes the ghost until the real best is beaten, so a ghost appears after the first ride. Its tag then says "Last ghost" and not "best".
- The ghost cannot be hit, takes no coins, and shrinks away when it is within 2.5 m of the rider, so it never hides a tree.
- The figure is hidden from 200 m ahead, and as soon as it is 8 m behind, where it would stand in front of the camera. From 8 m ahead it has a small marker over its head. The tag stays for gaps up to 300 m.
- A switch in the settings turns it off.

**Known limit:** after a big speed upgrade the old ghost is soon left behind. The next new best replaces it with a faster one.

**Saving:** in a file of its own, with the same safe write and backup as the main save. A damaged ghost file only means no ghost. A ghost from before an update that changed the hills is dropped, and the next ride makes a new one.

## 2. Combos you can bank or lose

**What the player sees:** under the ride display a tag such as "9 x 3", with a thin bar that empties. Then "Banked +27", or "Combo lost" in a crash.

**Rules**
- Flips by the player (2 coins) and close calls (5 coins) are tricks. Flips that big jumps do by themselves are not.
- Each trick adds its coins to the pot and 1 to the multiplier, up to x5. One trick alone pays the same as today.
- The bar holds 2 seconds and only runs down on the snow. A new trick fills it up. When it is empty the pot is banked.
- A crash loses the pot. Starting a jetpack flight or leaving from the pause menu banks it.
- The ride's income multiplies the banked coins, as it does now.
- Rush and the goals count tricks exactly as before.
- The result screen shows one "Tricks" line in place of the separate flip and close-call coins.

**Balance:** the bot must still need 40 to 220 runs for all rides. If combos pay too much, the highest multiplier drops before any price goes up.

## 3. One second chance per ride

**What the player sees:** after the fall, a small card: "180 m to your best", a button "Get up" with 100 coins on it, and "End ride".

**Rules**
- Once per ride, for 100 coins, paid from the purse plus what this ride has earned. If that is not enough, the card is skipped.
- The card also waits until the ride is at least 500 m long, so a quick fall at the start still leads straight to a new ride.
- No countdown. The player may think.
- The rider rolls off again from the same place, and nothing can hit them for 2.5 seconds. An avalanche that buried them is over.
- The distance goes on and counts for the best. The ghost waits during the fall.
- The combo that was lost stays lost.

**Saving:** at the fall, the unfinished ride is written into the save. If the game is closed while the card is open, the next start pays out that ride, once. No coins are lost and none are paid twice.

## 4. A talent for every rider

**What the player sees:** in the garage, one line under each rider. It replaces "Riders look different and ride the same".

| Rider | Price now | Talent |
|---|---|---|
| Pip | free | Getting up costs 50 in place of 100 |
| Waddle | 500 | Ice gives 50% more extra speed |
| Bruno | 800 | Speed pads push 30% harder |
| Bao | 1,400 | Close calls count from 1.4 m in place of 1 m |
| Mochi | 2,000 | Hops 30% higher |
| Holly | 3,200 | Jetpack lasts 9 seconds in place of 7 |
| Olive | 4,500 | Falls 10% more slowly |
| Flurry | 6,500 | The shield takes two hits |
| Bolt | 9,000 | The magnet lasts 16 seconds in place of 10 |
| Yuki | 12,000 | Avalanches are slower, so easier to outrun |
| Ember | 15,000 | Rush lasts 11 seconds in place of 8 |

**Rules**
- Prices stay. Riders that are already bought get their talent at once.
- The speed cap of 82 m/s and flights under 5.5 seconds hold for every rider and ride. Tests check all 110 pairs.
- No rider may bring the bot more than 25% more coins per run than Pip. Numbers in the table are lowered until that is true.

## 5. New places further down

**What the player sees:** every 1,500 m the slope reaches a new place, with its name on the screen. The first visit puts a stamp in a travel book on the Goals screen and pays coins.

| From | Place | Light | New to see | First visit |
|---|---|---|---|---|
| 0 m | Pine forest | day | as now | start |
| 1,500 m | Shipwreck shore | evening | ships frozen into the banks, masts, lanterns | 100 |
| 3,000 m | Lights village | night, northern lights | small houses with lit windows, strings of lamps | 200 |
| 4,500 m | Crystal canyon | deep blue | tall crystals, high ice arches | 300 |
| 6,000 m | Storm peak | storm | broken towers, flags torn by the wind | 500 |

After 7,500 m the places come round again.

**Rules**
- New shapes stand outside the slope, where today's cliffs are, or high above it. Trees, stones and crystals that can be hit stay exactly where they are, so the places change nothing about fairness.
- The canyon is open at the top. A closed roof would be hit by jumps, the jetpack and the camera.
- Each place uses at most three new shapes, drawn as pools like the trees. Only the current and the next place are drawn.
- All art is original and built in code, like the rest.

The light order gains one step, so night and storm move to the distances in the table.

## Approaches

**Ghost**
1. *Match by riding time, from saved places* (chosen). Always shows what really happened, even after the game's numbers change.
2. Save the steering and ride it again. Smaller file, but any later change to speed or hills would send the ghost into a tree.
3. Match by distance. The ghost would always be level with the rider, so there is no race.

**Combo loss**
1. *The whole pot is lost in a crash* (chosen). This is what the ideas page described, and it makes banking matter.
2. Only the extra from the multiplier is lost. Kinder, but hardly felt.

**Coins at a fall**
1. *Write the unfinished ride into the save, settle it after the choice* (chosen).
2. Pay at the fall and correct it later. Goals that add up over many runs would count twice.

**Delivery**
1. *One feature at a time, in the chosen order* (chosen). Each can be tried and changed before the next.
2. All five together. Harder to test, and nothing to try until the end.

## Checks

For each feature: rule tests first, then the click-through test, then Chrome and the Android emulator, and the stutter and drawing-cost tools for anything that is drawn. These situations need a test of their own:

- An old save, a damaged ghost file, and a ghost from last week.
- The game closed while the second-chance card is open, then started again.
- A fall in the air, on ice, in an avalanche and at the bank, followed by getting up.
- A combo running when the ride is paused, when a jetpack starts, and when the player leaves.
- Two riders with different talents, one after the other, with nothing left over from the first.

The smooth feel on a real phone still has to be judged by the owner. The emulator cannot show it.

## Left to the builder

File names, exact colours and shapes, sounds, and where a tag sits, as long as the middle of the slope stays free.
