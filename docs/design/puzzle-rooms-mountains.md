# Puzzle rooms, step 4, island 5: the Mountains' two levels (2026-12-25)

**Status: APPROVED by the user on 2026-12-25 and BUILT in 0.6.73** (plan: [puzzle-rooms-plan-8](puzzle-rooms-plan-8.md)). Part of step 4 of [puzzle-rooms](puzzle-rooms.md); the ladder is in its § 8. The pair before it:
[the longer Fortress](puzzle-rooms-fortress.md). Rules of every object today: [puzzle rooms](../gameplay/puzzle-rooms.md).

## Why and what

The ladder gives the Mountains the **twin Crushers**, five rooms per level. The user's idea: pushing one makes the other do the mirrored move, to reach things that are
normally impossible. The Fortress taught "build the road, then let the machine run". The Mountains teach **"move the one you cannot touch"**.

- **Goals:** one new idea per room, the last room mixes them; a mistake costs a walk or a reset, never a life.
- **From the user's last lesson (the Press, room 7):** other ways of solving a room are impossible, and the signs hint at the rule, never at the steps.
- **Not here:** magnet (Frozen Coast), Echo Bell (Caves), corner blocks together with twins.
- **It fails if** a room can be crossed without the brother, if the player cannot tell who is whose brother, or if the Gummy's rooms become a race.

## Approaches

| | Trade-off |
|---|---|
| **A. Twins in both levels (RECOMMENDED)** | one new object, learned in the first level and used in another way in the second: there the brother is the Gummy's bridge. Nothing else to teach |
| B. Twins, plus a new wind object that pushes the Gummy | each level has its own novelty, but wind makes the Gummy's walk a matter of timing, and it is one more object to build |
| C. Twins only in the Crusher level | cheapest; the Gummy level would repeat plates, arrows and spikes with snow on top |

## The new rule: twin Crushers

- Two Crushers with the **same scarf**. Bump, pound or push one and the other does it too, at the same time: **up and down the same, left and right swapped**.
- **(my call)** Yours decides. If yours cannot move, nothing happens. If the brother cannot, he shivers with a dull thud and **yours moves alone**: from then on they
  are at another distance. Most rooms are about that.
- One Activator launches both, each towards his own arrow (swapped sideways too). After that everything is as today: they break one cracked wall each and hit
  Activators.
- **(my call)** The brother never goes into a cell with a Gummy or a player in it: he stays. If one of them explodes, the other is an ordinary Crusher.
- **(my call)** It works both ways: if you ever reach the brother, moving him moves yours. Pairs never reach outside their room, and the reset brings both back.
- In the editor it is a pair number on the Crusher, not a new object. `0` is today's Crusher, and no level already built changes.

## Getting there: 5-2, The Cable Car Pass

Earlier ways in: a tree house, a hut, a ledge under the path and a fake wall. This one is **an old cable car that goes down**.

The second cliff has a small cave with an extra life, low on its right side. Behind it the cave now goes on: an old cabin, still running, goes down into the rock, and the
secret exit is at the bottom. `o` exit, `C` where the cabin stops, `v` the life that is there today, `*` new snow block, `M` spikes.
```
    6         7         8
    012345678901234567890
13  #############........
14  ##........###........
15  ##........###........
16  ##.....C.............
17  ##.........v.........
18  ##.......####*MMMMMMM
19  ##.......############
20  ##.......############
21  ##........###########
22  ##.C......###########
23  ##.......o###########
24  #####################
```
- You reach the cave from the second cable car, when it is at the bottom, or by dropping off the cliff close to the wall. The new block makes both comfortable.
- The cabin never stops, so whoever falls down the hole waits for it and goes back up: nobody gets trapped.
- An **important sign** on top of the cliff shows the cave (single player only). Text idea: "Every cable car here is on the map. Well, all but one."
- Only solid rock becomes empty, plus that one block. The sign and the cabin go last in the list of objects, because saves remember lives by position.
- The second level opens by finishing the first.

## Level 1: "El Glaciar de los Gemelos" / "The Twins' Glacier" (`glaciar_gemelos`)

The brothers live in chambers of ice you can see but not enter. `R` reset, `A` `B` Activators, `T` your Crusher, `t` his brother, `X` cracked wall, `D` door,
`p` plate that works only once, `|` exit, `=` drop-through platform.

**Room 1, the other way round.** `A` launches both upwards; `B` opens the exit and only the brother can hit it. He must go left, so push yours right.
```
 1 ######################
 2 #..........#...B....##
 3 #..........#........##
 4 #..........#........##
 5 #..........#......t.##
 6 #..........###########
 7 #....................#
 8 #....................#
 9 #...A................|
10 #....................|
11 #R.....T.............|
12 ######################
```
**Room 2, the stepping stone.** No Activator. The crevasse is too wide to jump, and the brother hangs over it, too high and too far. Bring yours down and to the
right: he comes down and to the left, and becomes your step. Falling in costs a climb.
```
 1 ##########################
 2 #........................#
 3 #........................#
 4 #........................#
 5 #........................#
 6 #..................t.....#
 7 #...T....................#
 8 #..===...................#
 9 #........................|
10 #.===....................|
11 #R.......................|
12 ##########.......#########
13 ##########.......#########
14 ##########=......#########
15 ##########.......#########
16 ##########################
```
**Room 3, the distance.** Both are launched downwards and the brother must be over the shaft, five tiles to his left. Yours only has three before the wall. So first
push yours AWAY: his chamber ends there, he cannot follow, and you gain the two tiles that were missing.
```
 1 ##########################
 2 #..........###.......t####
 3 #..........#####.#########
 4 #..........#####.#########
 5 #..........#####B#########
 6 #..........###############
 7 #........................#
 8 #........................#
 9 #...A....................|
10 #..........#.............|
11 #R.....T...#.............|
12 ##########################
```
**Room 4, both at once.** The plate works once and launches yours left and his brother right: yours must hit `B` and he must break the exit, on different rows. His
way is blocked by one block hanging and one standing; only the row in between goes through. Lead him under the hanging one, and use it: he cannot go up, so yours
rises alone to `B`.
```
 1 ##############################
 2 #............#################
 3 #............#################
 4 ##...........#################
 5 #B...........#################
 6 ##...........#################
 7 #........===.#################
 8 #........T...#.......#.......#
 9 #......=====.D....t..#.......X
10 #...===......D...............X
11 #R.........P.D.....#.........X
12 ##############################
```
**Room 5, everything.** The plate is on the other side, so the brother is your step AND what breaks the exit, while yours has to be in line with `B` before you
cross. He starts tucked under a rock: raise yours alone, one tile too far, and come back down, so that he drops below the rock and can come out.
```
 1 ###################################
 2 #...............................###
 3 #...............................###
 4 ##..............................###
 5 #B..............................###
 6 ##.========.....................###
 7 #.............................P.###
 8 #.==...T.....................######
 9 #.=========..........##........X..|
10 #....................#t...===..X..|
11 #R...====......................X..|
12 ################.......############
13 ################.......############
14 ################=......############
15 ################.......############
16 ###################################
```

## Level 2: "La Expedición del Gummy" / "The Gummy's Expedition" (`expedicion_gummy`)

The Gummy walks above and you work below. The brother is up there with him: in a hole he is a bridge, and on the road he is a wall. `g` Gummy, `o` burrow, `A` releases
him, `M` spikes out, `}` `{` arrows, `p` `q` plates.

**Room 1, the bridge.** Push yours right until the brother is over the hole, then pound it down until he fills it.
```
 1 ########################
 2 #......................#
 3 #......................#
 4 #................t.....#
 5 #.g..................o.#
 6 ############.###########
 7 #...........#..........#
 8 #......................#
 9 #....T...........A.....#
10 #...=========..........|
11 #R.....................|
12 ########################
```
**Room 2, his ceiling.** Yours starts too low: it reaches the floor before he reaches the hole. Before lowering him, raise yours twice: he already touches his ceiling
and stays. Then lead him under the hanging block and down.
```
 1 ########################
 2 #.........#......t.....#
 3 #.........#............#
 4 #......................#
 5 #.g..................o.#
 6 ########.###############
 7 #.......#..............#
 8 #......................#
 9 #......................#
10 #.==...................#
11 #....T............A....|
12 #...============.......|
13 #R.....................|
14 ########################
```
**Room 3, three things at once.** The hole and two pairs of spikes, one per plate, and only one of you. Once the brother is in his hole he cannot move sideways, so
yours is free: leave it on one plate and stand on the other.
```
 1 ##########################
 2 #..............#.........#
 3 #..............#.........#
 4 #..............#..t......#
 5 #.g................MM..o.#
 6 ############.#############
 7 #...........#............#
 8 #........................#
 9 #...T..................A.#
10 #.=========..............|
11 #R...====...p......q.....|
12 ##########################
```
**Room 4, the same bridge twice.** Two holes and one brother. The Gummy crosses the first and walks to and fro between the arrows for as long as you need. Lift the
bridge over his head, carry it to the second hole and turn the arrow with `B`.
```
 1 ##############################
 2 #............................#
 3 #............................#
 4 #.............t..............#
 5 #.g.........}...{..........o.#
 6 ########.##########.##########
 7 #.......#..........#.........#
 8 #............................#
 9 #.............T..............#
10 #........==============......#
11 #...A.....................B..|
12 #.....................==.....|
13 #R...........................|
14 ##############################
```
**Room 5, everything.** The bridge first. While the Gummy waits between the arrows, raise yours three times: the brother stops at the ceiling, just above the Gummy's
head, and yours ends one row higher, in line with `B`. The plate launches both: he flies over the Gummy and breaks the wall, and yours turns the arrow.
```
 1 ################################
 2 ################################
 3 ################################
 4 #.............t...........X....#
 5 #.g..........}........{...X..o.#
 6 ########.#######################
 7 ##......#......................#
 8 #B.............................#
 9 ##...........T.................#
10 #........=============.........#
11 #...A........................P.|
12 #.................===.......==.|
13 #R.............................|
14 ################################
```

## The rest (builder's calls, the user can change them)

- No enemies, no stars; `modes: []`; the Mountains' music (`montana_2`, `montana_1`); `parTime` 250 and 300, `timeLimit` 1800; one important sign per room that shows the
  exit or the burrow, never the solution. The one of room 1 says the rule: "What one does, his brother does the other way round."
- **Looks:** snow, packed ice and blue rock; the chambers have an ice front you see through. The twins are today's Crusher with a knitted scarf and bobble hat, one
  colour per pair. Without an Activator they show no arrow. New sprites, and one new sound for the brother who cannot follow.
- **Prize:** `pieza_nieve_1` and `pieza_nieve_2`. The picture: the two brothers and the Gummy on a summit, tied to the same rope.
- **Checks:** those of the Jungle and the Fortress: every solution with real input, unprepared, after a reset, at 20 FPS, the five rooms in a row, `EXPECT=no`; every
  placement tried in the rooms with a launch; and every room already built with a Crusher still behaves the same.

## Measured with a throwaway copy (2026-12-25)

Two checks. A search program that tries every order of moves, with a monster that jumps two tiles farther than the real one; and the real game with real player input,
at 60 and at 20 frames per second. Preview, with placeholder art: `~/FlappyMonster_pruebas/puzles_montana/vista_previa.png`.

| | Result |
|---|---|
| The ten rooms, played to the end | 10 of 10 at 60 FPS and 10 of 10 at 20 |
| Without its idea (pushing sideways, going down, going up or using a blocked brother, whichever it needs) | no way out in 9 of the 10 rooms |
| Glacier 5 | the way above is the shortest. Two much longer ones exist (26 and 72 moves, against 9), and both also need the distance to change |
| Expedition 4, all 547,095 situations | the shortest way is the one above |
| Expedition 4, not using the arrows | worked out, not played: the Gummy takes about 4.6 s to reach the second hole; the eleven pushes alone take 3.9 s, and there are also two bumps, a climb and two pounds |
| The real jump | 3 tiles walking, 4 running. Every jump in these rooms is 3 or less; the crevasses are 7 |
| From the second cable car to the cave, without the new block | 10 of 10 running, 2 to 4 of 10 walking |
| The same, with the block | 10 of 10 walking and 10 of 10 running |
| Dropping close to the wall, without and with the block | 0 and 10 of 10 |
| The old cabin | 3.5 s to the bottom; from the bottom you can ride it back up |
| Today's puzzle rooms, with the twin rule in the code | their tests pass |

**`level_solve` cannot say whether 5-2 can still be finished**, because it does not ride cable cars (it failed the same way before). Only solid rock was emptied and one block
added, so its route is the one of before.

**Changed while building (0.6.73):**
- The sign of Glacier 1 says "like in a mirror" instead of "the other way round": "the other way round" could also mean up and down.
- The platforms are frost planks (`frost_platform`): the ice ledge slips, and pushing needs a firm step.
- Behind the brothers' chambers there is ice brick, and behind the crevasses dark rock: with the glacier's ice they looked like water.
- **Glacier 2 and 5 are not the ones drawn above.** The independent review crossed both without the brother with a late double jump (walk off the edge, fall a little, jump, jump again as late as
  possible: 7 tiles at the same height, up to 9.5 from high up; the 4 tiles in the table are only the comfortable jump). Glacier 2: crevasse of 8, a rock down to three tiles from the floor before it, the brothers
  start level. Glacier 5: a rock on the brother's right, so that launched without dropping him he does not reach the wall. Searched again with the real reach: no way without the brother.
- The left wall of rooms 2 to 5 is open in the rows of the exit before it: the way in. The search had already counted it as open.

**For the user to judge:** whether it is clear at first sight who is whose brother, whether Glacier 4 and 5 are a good challenge or too many steps, and whether the way in is
too well hidden.
