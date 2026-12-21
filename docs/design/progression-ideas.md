# Progression without "blocked: go and find what opens it"

**Status: approach B chosen by the user (2026-12-20), first batch 2, 1, 4 in that order. Their reminder: in water, unlike
in lava, the monster CANNOT swim.** So no route of any idea may ask for swimming: every flooded stretch has a dry route
above it and a way out from its bottom (`watertraps`).

## 1. The problem (the user, 2026-12-19)

Nearly every level with a door or a key has the same shape: walk forward, the way is blocked, look for what opens it,
come back, go on. A few times is fine; so many times is repetitive, even when the opener changes. Wanted: new,
completely different, original ways to block the way, to open it, or to make levels progress.

Audit of the level files: 17 levels have a door. 12 of the 35 normal story levels (`playa_rebotes`,
`canon_trampolines`, `arrecife_globo`, `templo_de_los_pesos`, `fabrica_morteros`, `cumbres_escarcha`,
`bahia_de_las_mareas`, `bajo_el_hielo`, `cavernas_cristal`, `templo_del_eco`, `via_estelar`, `caldera_roja`), plus 2
bosses, 2 secrets and the tutorial. 4 use a key. Bomb rocks and ON/OFF blocks are not in this count.

Cause: changing the opener (key, scale, bomb, switch) does not change what the player DOES. The rule "the player meets
the problem before its switch" ([signs-and-switch-order](signs-and-switch-order.md)) made it stronger. It stays valid
for the doors that remain.

## 2. Ideas

| # | Idea | What the player does | Candidate | Cost |
|---|---|---|---|---|
| 1 | **The runaway goal** (BUILT 0.5.320, § 5) | a Crabby steals the goal flag and runs through the level; cut it off by the high or low route | `canon_trampolines` | new goal thief |
| 2 | **There and back** (BUILT 0.5.318-319, § 4) | the goal is beside the start, out of reach; the far end sets off the tide, and the way back is the same terrain, flooded, with other routes | `bahia_de_las_mareas` | level work, existing flood |
| 3 | **Your echo** | a bell records your next seconds; then a ghost repeats them and weighs, presses and holds like you: you cooperate with yourself | `templo_del_eco` | new system, the most expensive online (§ 7: BUILT 0.5.324) |
| 4 | **The enemy is the tool** (BUILT 0.5.323, § 6) | no switch: bait a Beetle into charging the cracked wall | `templo_de_los_pesos` | new reaction of the Beetle + a wall for Adventure |
| 5 | **One seed, three places** | carry one seed; each planting spot opens a different route, all reach the end | `senda_del_dosel` (no door today) | level work (§ 8: BUILT 0.5.326) |
| 6 | **The way closes behind** | everything starts open and collapses / freezes / fills as you pass: choose a branch, no return | `bajo_el_hielo` | level work + maybe a collapsing tile (§ 9: built 0.5.328, reverted by the user; `freezehole` kept) |
| 7 | **Any two of three** | a central room shows three wings; two are enough, in any order, each changes the room | `cavernas_cristal` | BUILT 0.5.330 (§ 10) |
| 8 | **The toll** | the way is open, but you must give something up: leave the helmet, or go light over a weak bridge | `caldera_roja` | BUILT 0.5.333 (§ 11), the user's own design |
| 9 | **The level is the machine** | the player redirects the belts, and the factory itself carries them to the next room | `fabrica_morteros` | NOT DONE: the user likes the level as it is (2026-12-21) |

Levels with the user's hand edits (`cavernas_cristal`, `caldera_roja`) are changed only with small patches, never rebuilt.

## 3. Approaches

- **A. Change only the locks**: same maps, other openers. Cheap, but the player still goes, fetches and returns.
- **B. One structure per level (recommended)**: at most ONE classic door per island; every other door level gets its own
  idea from § 2, and no idea is the core of more than two levels. Start with a batch of three.
- **C. Remove the doors and leave the routes open**: fastest, but loses the reason to explore that the user asked for.

Recommended first batch: 2 (cheapest, proves the idea), 1 (the most fun to see) and 4 (reuses an enemy).
3 is the most original; it goes after them because of its online cost.

## 4. Idea 2 built: `bahia_de_las_mareas` (0.5.318; finished, played and passed by the user in 0.5.319)

- **Out:** the user's level as it was, without its two doors and their switches. The ship is crossed over the deck at
  high tide or through the hold at low tide.
- **The goal** is on an ice ledge over the START (4 rows up; the double jump reaches 3). An important sign at the start
  shows it. The far end (the lighthouse) has the only Activator: it opens the sea.
- **Back:** one flood over the whole level (`id` 10, `switch`) rises to the top of row 16. Eleven ANCHORED icebergs
  ([carry-and-push](../gameplay/carry-and-push.md#the-iceberg-floating-ice)), stranded on the docks on the way out, float
  and become the stepping stones to planks on row 13, the warehouse roof and the goal. New checkpoints: lighthouse, market.
- **The monster cannot swim:** the whole way back is dry. NO bubble columns (the user, 2026-12-20, after 0.5.318 put 16):
  "that is what the icebergs and the rising and falling water were for, to push them and build your own way"; the columns
  cancelled the level's main mechanic. Do not put them back.
- **Races:** in a race it is enough to wait beside the goal. 0.5.318 meant to take the level out with `modes: []`, but the
  game ignored an empty list; since 0.5.319 `[]` = no online mode. The level has no list now (races on): the user's call.
- The level has the user's hand edits, so it was PATCHED (`tools/levelgen/bahia_ida_y_vuelta.py`), never rebuilt.
- `iceberg_rules bahia` runs the real ice and sea.

### What the user changed, and why it matters (0.5.319)

Without it the level was "rubbish", in their words: neither playable nor fair. **The rule to copy: when a level changes
state, falling in the new state must have its own way back, opened by the SAME event.**

- **The way back for whoever falls.** The lighthouse Activator frees the sea and also opens the ON/OFF blocks (OFF, red).
  On the way out they close holes at the foot of the docks (columns 27-34 and 70-80, rows 23-25) and the base of the
  lighthouse (154-155); the tunnels behind them are false wall (`fake_solid`), so they look like solid rock. Once the sea is free they are open: even somebody who falls right beside the GOAL walks the whole
  seabed to the right, through the docks, the warehouse, the hold and the lighthouse, to a shaft (163-165) with four
  trampolines that comes out, through a one-way floor, at the lighthouse, where the climb over the ice starts again.
- **Falling costs time, not the run:** the punishment is walking back, never being stuck until death. Vents along the
  seabed give air.
- **The player has already seen it:** the red blocks are in sight on the way out, closed, and make sense on the way back.
- **The same blocks steer the way out:** they close the ship's upper passage (106 and 116), so it is crossed by the hold.
- **The way back is higher** than mine: the ice stern, the mast yards, a plank over the market and two Gusts, to the
  warehouse roof (checkpoint there).

## 5. Idea 1, the runaway goal: `canon_trampolines` (BUILT 0.5.320-321)

How the thief works: [flag-thief](../gameplay/flag-thief.md). Approved by the user on 2026-12-20; waiting for them to play it.

- **Out:** the key, its door, the Activator and the red wall. The finish is ONE tile (column 115) instead of six: a Crabby
  carrying six did not look right (the user).
- **The fake ending** (0.5.321, the user's idea: the thief waits at the goal, not at the start): the level is crossed as always
  and, one step from the goal (column 115), the thief takes it. The old end wall opens on a NEW stretch, columns 120-224.
- **Stage 1** (146-156), under a slab. **Stage 2** (180-190), under a roof of bricks (ground pound) with slats at both ends
  (drop through). **Stage 3** (209-218), around a pillar it climbs, under two slat platforms.
- Between stages, a low way (the thief's) and a high way of slabs and trampolines; every obstacle can be crossed both ways.
  Checkpoints at 121, 162 and 206.
- 0.5.320 had the flag at the start and the three stages inside the old level; the trampoline at 55 stays from then.
- The key's sand hides a star; the key's chamber, now open, has two stars and an apple.
- One sign after the theft, single player only: it never looks up.
- **Online races:** the fixed goal, no thief, and no wall.
- The level has the user's hand edits: PATCHED (`tools/levelgen/canon_ladron.py`, then `canon_persecucion.py`), never rebuilt.

## 6. Idea 4, the enemy is the tool: `templo_de_los_pesos` (BUILT 0.5.323, the user's direction 2026-12-20)

The user (2026-12-20), on the first draft (one cracked wall instead of the three doors, the Beetle brought across three
rooms): **keep the Activators, the doors and the level's own mechanics, and ADD the Beetle's charge as the way into the
parts of the level that progress needs.**

- **The cracked wall** (`crackwall`, until now Flappy only) also works in Adventure with `breakBy = ram`: nothing the player
  does breaks it (jumps, stomps, ground pounds, bombs); only something CHARGING into it (the Beetle, `ram` behaviours).
- **Scale wing:** its entrance from the hall (columns 53-54) is a cracked wall. A Beetle walks the hall: lure it, stand
  against the wall, let it see you and jump out of the way.
- **Tunnels wing:** the column of boxes at 127 (the thrown Beetle broke them) becomes a cracked wall: the Beetle of that room
  has to CHARGE it.
- **Mouths wing:** unchanged (its own way in).
- The three Activators and the three doors stay.
- **Fairness:** the Beetles respawn if they die; a wall never breaks by itself.
- **Online:** the walls are entities of the shared simulation; their state travels.
- The level has generated parts; PATCHED (`tools/levelgen/templo_embestidas.py`), never rebuilt. A sign by the first wall:
  «…You need something with a horn… and a very bad temper». The user plays it and decides.

## 7. Idea 3, your echo: `templo_del_eco` (BUILT 0.5.324-325, passed by the user)

How the bell works: [Echo Bell](../entities/traps-and-mechanisms.md#echo-bell-echobell-05324). The user chose, on the
draft: **when the bell rings, the player goes back to it** (not "stay where you are and the echo starts at the bell").

- **The Echo Bell** (`echobell`, Mecanismos, single player only): touch it and it listens (22 s here); when it rings you
  go back to it and your see-through echo repeats what you did: it weighs, hits the Activators and bricks you hit, and
  makes their noise.
- **In the temple:** the bell stands beside the great door (60,45). The door (63,45) now closes 8 s after opening, in
  single player only (`soloClose`); its Activator stays in the left wing (8,25), about 15 s away by the central shaft and
  the row-28 corridor, so alone you never make it back. Record the climb to the Activator, go back to the bell, wait at
  the door: the echo hits it, the door opens, and the noise pulls the Gloomies to the echo, far from you.
- The balcony sign (45,12) now names the Activator (online it is still true) and its camera shows the door AND the bell; a
  sign beside the bell (single player) explains it.
- **Online:** no bell; the door stays open from its Activator as before.
- **The user's playtest (0.5.325):** "quite good"; but hitting the Activator late in the recording opened the door for
  real, it was still open when they were sent back, and they passed without the echo. Now, while the bell listens, an
  Activator only remembers the hit; the echo presses it.
- **Played and passed by the user on 0.5.325 (2026-12-20): "all OK".**
- **Not built from the draft:** the scale at the OFF-block bridge (the bridge already has its own Activator and the level
  needed nothing more), and the second Activator inside the door: two Activators on one door add up as ONE signal
  (`Level:signal` is an OR), so the second hit would not open it, and nothing past the door drops you back west (the
  checkpoint at 66 is inside). The echo weighs on scales anyway (tested), ready for another level.
- The level has hand edits: PATCHED (`tools/levelgen/eco_campana.py`), never rebuilt. The user plays it and decides
  (the 22 s and the 8 s are guesses: no bot climbed the shaft).

## 8. Idea 5, one seed, three places: `senda_del_dosel` (BUILT 0.5.326-327, passed by the user 2026-12-20)

The user chose, on the draft: **the three spots spread along the level** (not side by side at the start).

- **One seed** in the start clearing (7,21), lasting 120 s; the two old seeds (33, 62) are gone. A sign beside it
  (single player): one seed, no bridge, three good spots.
- **The river is a gorge** (141-155): no stepping stones, no bridge (in any mode), deep water at the bottom. A **branch**
  (row 12, 135-157) crosses it: the goal is reached only from above. Online too: racers share the seed and its plant.
- **Spot 1, early: the mound at 36-38.** The plant reaches the canopy; steps (rows 13, 11, 9) climb to a NEW **high
  canopy** (row 8, 56-127, gaps of 2, two Beetles, no plants) that ends on the tower top (a checkpoint there) and the
  branch. It is out of reach from everything below (5 rows or more above any floor).
- **Spot 2, middle: the pyramid top (87).** The plant's crown is 2 rows below the high canopy (a double jump).
- **Spot 3, late: the step on the bank (138-139).** You carry the seed through the lower gallery (put it down to throw
  the Beetles at the plant gates); the crown is 2 rows below the branch.
- New stars: (60,6) and (100,6) on the high canopy, (107,21) in the lower gallery, (146,11) on the branch.
- **Falls:** off a high route you land on the ground, which leads back to your plant (120 s) or, wilted, to the seed in
  the clearing. Off the branch into the gorge: back at the tower checkpoint (routes 1-2) or the bank checkpoint (route 3,
  the plant is still there).
- The menu background keeps the old level (`assets/story/sets/menu_jungla.json`, its nav graph copied).
- The piranha of the river is gone (the gorge has no pool to swim in).
- **The user's verdict on 0.5.326 ("good", 2026-12-20) and their edits:** the gorge deeper with four piranhas, Crabbies on
  the branch, Gummies and a Crabby on the high canopy, two carnivorous plants by the first steps. Rejected: the bridge that
  existed in the editor and vanished when playing in single player (`soloclear`, 0.5.326): "things that make no sense",
  what stood on it fell. 0.5.327 removed the bridge in every mode and the `soloclear` type itself; the two Crabbies the user
  had put on the bridge went with it. Their idea, made a base rule: **any entity that falls into a Void dies** (an enemy
  bursts; boxes break and come back; the seed goes home).
- PATCHED (`tools/levelgen/dosel_semilla.py`, then `dosel_sin_puente.py`), never rebuilt: `levels_jungle_1.py` would erase it. The user plays it and
  decides; the solver does not plant seeds.

## 9. Idea 6, the way closes behind: `bajo_el_hielo` (BUILT 0.5.328, REVERTED 0.5.329 by the user)

**The user's verdict after playing it (2026-12-20):** "better leave it as it was before, the new mechanic did not quite
convince me in practice", BUT keep the freezing mechanic (`freezehole`), it may be useful later. 0.5.329 restored the
level exactly as before 0.5.328 (door and Activator included); `freezehole`, its test and `tut.freezehole` stay.
What follows is what was built and rejected.

The user chose, on the draft: **a hole stays frozen for good** (not reopening after a while).

- **Out:** the door (125,11), its link and its Activator under the ice (137,17, water again).
- **Freezing holes** ([`freezehole`](../entities/traps-and-mechanisms.md#freezing-hole-freezehole-05328)) at 13-14,
  35-36, 53-54 (new: the ice there opened), 94-95, 113-114 and 134-135. Dive through one and it closes behind you: under
  the ice you must come up through another one further on. The lake (63-89) and the last pool (139-149) never freeze.
- **Three sections, each a choice:** start to 60 (surface over the glaciers and the igloo, or under the ice from 13 to
  35 or 53), the lake (icebergs on top or the cable car below, as before), 93-150 (the surface past the old door, or the
  channel and the deep basin under it).
- **Never stuck:** a hole never closes if it is the last way out of its water, nor with someone in it. Each hole of the
  level has another exit at the start (tested).
- Four new stars under the ice (25,14), (47,17), (105,13), (130,17); a sign by the first hole.
- **Online:** a hole closes for everyone after the first diver (the race leader shuts a way for the rest).
- **Not built from the draft:** the thin ice that "breaks behind you" on the surface: the existing thin ice only cracks
  while stood on, so a runner never breaks it; the surface stays as it was.
- The level has the user's edits: PATCHED (`tools/levelgen/hielo_se_cierra.py`), never rebuilt. The user plays it and
  decides.

## 10. Idea 7, three crystals in any order: `cavernas_cristal` (BUILT 0.5.330, all three needed since 0.5.331)

The user (2026-12-21) chose the full version ("La versión completa con las tres alas"). Before, the geode (a big
low-gravity room, 93-124 × 6-39) had two doors in a row, one Activator each, both compulsory and both in the same room.

Now (patch `tools/levelgen/geoda_tres_alas.py`, refuses to run twice; the user's level is never rebuilt):
- **One door that counts** at (123,28): prop `need` = 3 (it was 2), three linked Activators, three crystals on it. See
  [traps-and-mechanisms](../entities/traps-and-mechanisms.md) § The door that counts.
- **Three wings in the solid rock**, each with its mouth in the geode and its Activator in the return gallery:
  1. **Wind**, upper left (64-94 × 4-16): ledges over spikes, two Gusts, the climb, a gallery with two holes. Activator
     (88,4). Out by a shaft and a window high in the geode (rows 10-11).
  2. **Falling spikes**, lower left (63-99 × 31-41): the run under six spikes, the climb, the gallery with two Crabbies
     that walk round the rock (floor and ceiling). Activator (87,31). Out down a shaft into its own mouth.
  3. **Jumps**, lower right (118-153 × 31-43): two brick floors to ground pound, two trampolines, the gallery. Activator
     (132,31). Out down a shaft into its own mouth.
- **Loops:** the shafts are 4-5 tiles deep and outside the low gravity, so nobody climbs them (double jump: 3 tiles).
- **Each Activator lights its crystal path** (ON blocks, `blockLinks`, `revealBlocks`): 1 the bridge between entrance
  and exit, 2 the porch of the wind wing's mouth, 3 a staircase up the right side. Paths never go away.
- **All three wings are needed**, in any order (three or four stars in each). The checkpoint at the geode's entrance serves all three.
- Out: the two Activators inside the geode and the second door (a star took its place in the entity list: extra lives
  are saved by position).
- Online race: the same, crystals shared.
- **The user's verdict (2026-12-21):** two of three felt odd ("I would rather all 3 switches were needed"): the choice
  is the ORDER, not what to skip. On the crystal paths: they do no harm and may stay, but a way back is only NEEDED where
  a fall would leave the player unable to go on (the Bahía); in low gravity the player jumps far and falls slowly. Do not
  add return paths by habit.
- Tests: `mechanics` `geoda` (any order; shafts not climbable; both trampolines reach their goal, real physics).

## 11. Idea 8, the toll: `caldera_roja` (BUILT 0.5.333, room moved 0.5.334; played and passed by the user)

Before (Volcano 8-2, 140 × 42, the user's hand edits: small patches only): gate shut → down the shaft → across the lower lake →
Activator (18,30) → back up → gate. The exact formula of § 1. My draft charged one heart or the helmet; its weak point was that
hearts come back at the next checkpoint. **The user's version replaced it (2026-12-21):**

- **The gate is a stone mouth that only takes valuable objects:** a helmet or a power-up. No hearts, no Activator.
- **The power-up** (fire resistance, (19,33)) is where the Activator was, now carried and used like the helmet. Two uses:
  1. feed it to the mouth and go on;
  2. carry it across the lower lake and use it on the RIGHT: dive under that shore into the **hidden room** (cols 61-77, rows
     30-38): helmet, extra life, apple, stars. The room has its own way up: a shaft (cols 76-77) with three geysers that comes out
     right before the mouth through a one-way platform (nobody gets down into the room that way).
- The room is optional but gives more. Measured by the test: 11 s from using it to the room, of the 20 s; without the
  resistance you die on the way, even with a helmet.
- **Never stuck, no cheese:** each item exists once and returns only when destroyed, eaten or used up.
- **The user's verdict on the first version (0.5.333):** the room was right under the power-up, so you could come out with the helmet,
  wait for the resistance to return, pay with it and keep the helmet for free. Their fix (0.5.334): DISTANCE, plus the room's own exit
  (the right shaft (62-66) only works going down, so without it everybody had to go back left past the power-up). Having both is
  still possible, but it costs crossing the lake twice; no special rule forbids it. The level grew 10 columns after col 69 (width 150).
- The helmet that lay in (59,33) moved into the room: dropping straight down from the mouth's ledge reached it for free.
- Patches: `tools/levelgen/caldera_peaje.py`, then `caldera_sala_derecha.py` (one shot each). The sign `tut.caldera` was rewritten, `tut.caldera_fuego` is new.
- Rejected while building: a long tunnel to the far side of the room (lava swims at 1.3 tiles/s: it took all 20 s), and a shelf in
  the corridor (the player is 1.3 tiles tall and got trapped under the ceiling).

## 12. What is left after the nine ideas (2026-12-21)

The rule of approach B is at most ONE classic door per island. Levels that still have one: `playa_rebotes` (key) and `arrecife_globo`
(bomb → deck → Activator → gate), both on the Coast; `cumbres_escarcha` (key, Snow); `via_estelar` (Star Island);
`fabrica_morteros` (Fortress, kept by the user). Only the Coast broke the rule; `arrecife_globo` no longer has a door (0.5.336).

### Idea 10, the balloon: `arrecife_globo` (BUILT 0.5.336-337, passed by the user: all OK, 2026-12-21)

My draft was: pound the pufferfish itself to inflate it, passage under the wall always open, wreck optional. **The user's version
(2026-12-21), better:** in the wreck, instead of the switch, there is a basketball pump; bomb the deck, find the pump, carry it to
the fish and ground-pound the pump. "The original intention of the level is kept, in a more original and fun way."

- Hold of the wreck: pump at (66,21) (was the Activator). The fish floats at (106,12), before the sea wall. No door left.
- The wall is 2 rows lower (top at row 6) so that balloon + rider fit under the ceiling; from the balloon's back it is still over 4 tiles, not jumpable.
- **Rejected by the user (2026-12-21):** I had sealed the passage under the wall and dug a flooded tunnel from the wreck to the far sea as a
  second route. "It completely invalidates the balloon fish and the pump." They removed it: the fish is the ONLY way over.
  Lesson: a new mechanic that is the point of a level gets no way around it.
- The islet (104-106) joined the shore: checkpoint, bomb, sign and apple moved to 99-103 (bomb and sign two tiles apart: UP reads the sign, it must not grab the bomb); the water at 105-107 is the fish's, with bubbles up.
- Patch: `tools/levelgen/arrecife_inflador.py` (one shot, already applied, before the user's edits; the level keeps the user's edits and is never rebuilt).
