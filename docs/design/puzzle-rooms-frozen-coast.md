# Puzzle rooms, step 4, island 6: the Frozen Coast's two levels (2026-12-25)

**Status: APPROVED by the user on 2026-12-25 (approach A) and BUILT in 0.6.74** (plan: [puzzle-rooms-plan-9](puzzle-rooms-plan-9.md)). **In 0.6.76 the rule of the magnets and six of the ten rooms
were replaced by [magnets-rework](magnets-rework.md)**: Shipyard 1, 3, 4 and 5, Stowaway 2 and 5. Part of step 4 of [puzzle-rooms](puzzle-rooms.md); the ladder is in its § 8. The pair before it:
[the Mountains](puzzle-rooms-mountains.md). Rules of every object today: [puzzle rooms](../gameplay/puzzle-rooms.md).

## Why and what

The ladder gives the Frozen Coast the **magnet**, five rooms per level. Until now a Crusher moved because you pushed it or launched it. The Mountains taught "move the
one you cannot touch". The Frozen Coast teaches **"call it, and decide where it stops"**.

- **Goals:** one new idea per room, the last room mixes them; a mistake costs a walk or a reset, never a life.
- **From the user's lesson (the Press, room 7):** other ways of solving a room are impossible, or cost the reset, and the signs hint at the rule, never at the steps.
- **Not here:** Echo Bell (Caves), gravity (Starway), twins or corner blocks together with magnets (they wait for the Final).
- **It fails if** hitting the switches blindly solves a room, if it is not clear at first sight which magnets are on, or if the Gummy's rooms become a race.

## Approaches

| | Trade-off |
|---|---|
| **A. Magnets bolted to the wall, switched by Activators, in both levels (RECOMMENDED)** | one new object. Where each one pulls is always in sight, so a room can be thought out before touching anything. In the first level it moves your Crusher; in the second, the Gummy's road |
| B. A magnet you push tile by tile, always on | it can be tried in every place, so there are far too many ways to solve each room by accident |
| C. A magnet you carry in your hand | the most fun to play with, but any Crusher could be taken anywhere: "impossible any other way" could not be promised |

## The new rule: the magnet

- One tile, solid, bolted. It has a **mouth** on one side. While it is ON it pulls **every Crusher in line with its mouth, however far**, until the first wall in between.
  One Activator can drive several magnets, some on and some off: a lever.
- **(my call)** The Crusher shivers for half a second, and then goes tile by tile (320 px/s) until it touches the magnet. **Once it sets off it arrives**, even if you switch it off.
- **(my call)** It never hurts and never pushes anybody: **if you are in its way it stops in front of you**. If you are standing on it, it takes you along.
- While a magnet holds it you cannot move it (thud). Switched off, it stays there, floating, and it is yours again.
- **(my call)** With two magnets pulling, the one that already has it keeps it; if none has it, the nearest one wins. To pass it from one to another, switch the next one on and then
  the first one off.
- A launch is stronger than a magnet. When it stops, a magnet that is on and in line calls it back.
- Only Crushers are iron. No Crusher of a level already built changes: there are no magnets there.

## Getting there: 6-2, Drifting Floes

Earlier ways in: a tree house, a hut, a ledge under the path, a fake wall and an old cable car. This one is **a hollow iceberg**.

In the nook of the tall iceberg there is a Gust that never leaves its spot. Behind it the iceberg is now hollow. `o` exit, `S` the Gust, `n` the new sign, `F` the floe,
`~` water, `t` the trampoline that is there today.
```
   4         5
   0123456789012345678
11 ...................
12 .....######........
13 .....####..........
14 ....##.............
15 ...n##.............
16 ..####o...S.FF.....
17 ..#########~~~~~~~~
18 ..#########~~~~~~~~
19 ..#########~~~~~~~~
20 ..#########t~~~~~~~
```
- You climb over the iceberg as always and drop onto the floe. The way in is **behind you**: jump back past the Gust. Going forward never touches it.
- The sign is important, single player only, and goes last in the list of objects (saves remember lives by position). Text idea: "That Gust never leaves its spot. What could it be guarding?"
- Only solid rock becomes empty (15 tiles, plus the exit). The Gust, the floe and the trampoline stay as they are.
- The bay (6-3) was the first idea, but its tunnels are the user's hand-made way back. Not touched.
- The second level opens by finishing the first.

## Level 1: "El Astillero Helado" / "The Frozen Shipyard" (`astillero_helado`)

`R` reset, `A` `B` `C` `E` Activators, `T` `U` Crushers, `>` `<` `^` `v` a magnet and where its mouth looks, `G` grate, `X` cracked wall, `|` exit, `=` drop-through platform.

**Room 1, it comes to you.** It is at the end of a corridor you do not fit in. `A` switches the magnet on and off; `B` launches it right. Call it, switch the magnet off, lower it to
the row of the wall and launch it.
```
 1 ########################
 2 #........###############
 3 #........###############
 4 #........###############
 5 #..B.....###############
 6 #........###############
 7 >..................T####
 8 #........###############
 9 #.==..A................X
10 #...==.................X
11 #R.....................X
12 ########################
```
**Room 2, the ferry.** The pit is too wide. Both magnets on the right are on; `A` switches the upper one off. If you just lower the Crusher one tile, the upper magnet takes it, and
the hanging rock sweeps you off it. Switch that one off, lower it three tiles while riding it, and the lower magnet carries you both across.
```
 1 ############################
 2 #.........#######..........#
 3 #.........#######..........#
 4 #.........#######..........#
 5 #.........#######..........#
 6 #.........#######..........#
 7 #.........#######..........#
 8 #..T...A..#######..........#
 9 #...==.................<...|
10 #==....................#...|
11 #R.....................<...|
12 ##########..........########
13 ##########..........########
14 ##########=.........########
15 ##########..........########
16 ############################
```
**Room 3, you are the stop.** The Activator `C` that opens the exit is under a grate: only a Crusher falling down that column reaches it. The magnet would take yours all the way to the
wall. Stand in its way, just under `A`: it stops in front of you, over the grate. Hit `A` again and it stays. `B` launches it down.
```
 1 ########################
 2 #.............G#########
 3 #.............G#########
 4 #......A......G#########
 5 #.............G#########
 6 >.............G...T.####
 7 #.=======###############
 8 #=.....................#
 9 #...............B......|
10 #..==..................|
11 #R.....................|
12 ########G###############
13 ########C###############
14 ########################
```
**Room 4, the merry-go-round.** Two Crushers in a sealed chamber and the same two levers for both. `A`: the right magnet that lifts, or the left one that lowers. `C`: the lower one
that takes them right, or the upper one that brings them left. `B` launches `T` left, and it has to hit `E`, which is in a row where no magnet stops it. So the other one has to go
up first: then `T` stops just under it. Solution: C A C C A A C, and B. Nothing here can go wrong for good.
```
 1 ########################
 2 ##..................v.##
 3 ##>UT.................##
 4 ##E...................##
 5 ##....................##
 6 ##...................<##
 7 ##.^..................##
 8 ########################
 9 #...A.......C......B...|
10 #......................|
11 #R.....................|
12 ########################
```
**Room 5, everything.** `C` brings it down in line with the left magnet, `A` calls it, and you stop it by standing on the post. Let it go, lower it two tiles while riding it, and the
magnet on the right ferries you both. `E` switches that one off; lower it two more and `B` launches it into the wall.
```
 1 ###################################
 2 #..........######..............T..#
 3 #.....A....######.................#
 4 #..........######.......E.........#
 5 >.................................#
 6 #.....#........................^..#
 7 #.....#.....................<.....#
 8 #.=========..........######...B...#
 9 #....................######.......X
10 #...C....===.........######.......X
11 #R...................######.......X
12 ############.........##############
13 ############.........##############
14 ############=........##############
15 ############.........##############
16 ###################################
```

## Level 2: "El Gummy Polizón" / "The Stowaway Gummy" (`gummy_polizon`)

The Gummy walks above and you work below, mostly with switches. The Crushers are its floor. `g` Gummy, `o` burrow (it opens your exit), `B` releases it, `M` spikes out, `p` plate,
`}` `{` arrows.

**Room 1, into the hole.** One lever, two magnets: when one is on the other is off. `A` brings the Crusher over the hole; `A` again, and the lower one pulls it in.
```
 1 ########################
 2 #.........#............#
 3 #.........>.......T....#
 4 #......................#
 5 #.g.................o..#
 6 ###########.############
 7 #..........^...........#
 8 #......................#
 9 #......................#
10 #......................#
11 #...A.........B........|
12 #......................|
13 #R.....................|
14 ########################
```
**Room 2, two holes, two levers.** `A` drives the two magnets under the holes; `C`, left or right. The holes are placed so that the **second** Crusher to arrive stops over the far one.
Lift the lower magnets before moving anybody: with a careless first hit one of them falls into the near hole, and only the reset gets it out. Solution: A C A C C.
```
 1 ########################
 2 #......................#
 3 #....>TU.........<.....#
 4 #......................#
 5 #.g..................o.#
 6 ######.########.########
 7 #.....^........^.......#
 8 #......................#
 9 #......................#
10 #......................#
11 #...A......C.......B...|
12 #......................|
13 #R.....................|
14 ########################
```
**Room 3, the trapdoor.** The two Crushers are part of the upper floor, and the burrow is downstairs, to the left. The Gummy walks to and fro between the arrows. `A` lowers the trapdoor,
which then plugs the hole of the lower floor. It must fall while walking **left**: lower it when the Gummy is on the far side, and it will drop in on its way back.
At any other moment it explodes, and as nothing lifts the trapdoor again, that costs the reset.
```
 1 ##########################
 2 #........................#
 3 #.g...}............{.....#
 4 ############TU############
 5 #........................#
 6 #........................#
 7 #.o......................#
 8 ############..############
 9 #...........^^...........#
10 #........................#
11 #....B.............A.....|
12 #........................|
13 #R.......................|
14 ##########################
```
**Room 4, one lever moves everything.** `A` lifts the first bridge, lowers the second one and takes your ferry across, all at once. So release the Gummy first, and leave only when it
has crossed the first bridge; it will wait for you between the arrows. `E`, on the other side, turns the arrow. Falling in costs a climb, back on the left.
```
 1 ########v###############v#########
 2 #.......................V........#
 3 #................................#
 4 #................................#
 5 #.g.........}.....{...........o..#
 6 ########U###############.#########
 7 #.......^...............^........#
 8 #................................#
 9 #................................#
10 #.....A..B.......................#
11 #.........................E......|
12 #................................|
13 #R...>T..............<...........|
14 ###########.........##############
15 ###########.........##############
16 ###########=........##############
17 ###########.........##############
18 ##################################
```
**Room 5, everything.** The Crusher of the upper floor is also the one missing in the lower floor, so lower it (`A`) once the Gummy has walked over it. And the spikes only
hide while there is iron on the plate, which is inside a grate: call the other Crusher (`C`), be its stop, and let it go there.
```
 1 ##################################
 2 #................................#
 3 #.g..............................#
 4 #########T#############..#########
 5 #................................#
 6 #................................#
 7 #.o.............M............{...#
 8 #########.#####C##################
 9 #........^......G................#
10 >...............p.............U..#
11 #....B.A....=====################|
12 #.........==.....................|
13 #R...............................|
14 ##################################
```

## The rest (builder's calls, the user can change them)

- No enemies, no stars; `modes: []`; the Frozen Coast's music (`nieve_1`, `nieve_2`); `parTime` 270 and 300, `timeLimit` 1800; one important sign per room that shows the exit or the
  burrow, never the solution. The one of room 1 says the rule: "An awake magnet calls all the iron in front of its mouth."
- **Looks:** a frozen shipyard: snow, blue rock, frost planks (they do not slip) and, behind, the hull of a ship on the stocks. The magnet is a crane's red horseshoe, bolted, with sleepy or
  wide-open eyes; while it is on, lines run along everything it pulls, up to the first wall, and it hums. New sprites and three new sounds (on, off, "clank").
- **Rooms are seen whole**, so hitting an Activator always shows what it moves.
- **Prize:** `pieza_costa_helada_1` and `pieza_costa_helada_2`. The picture: a Crusher hanging happily from the crane, with the Gummy asleep on top of it.
- **Checks:** those of the Mountains (real input, unprepared, after a reset, at 20 FPS, the five rooms in a row, late double jumps), random mashing of the switches, and every room already built
  still behaves the same.

## Measured with a throwaway copy (2026-12-25)

A prototype magnet in the real game, played with real player input, and a search program that tries every order of moves with a jump 3 % and 10 % longer than the real one. Preview, with a
placeholder magnet: `~/FlappyMonster_pruebas/puzles_costa_helada/vista_previa.png`.

| | Result |
|---|---|
| The ten rooms, played to the end | 10 of 10 at 60, 20 and 144 FPS |
| The five of each level in a row, each one after a bad try and its reset | 10 of 10 at 60, 20 and 144 FPS |
| Shipyard 1 and 2, every order of moves | only the solution above, with small variations |
| Shipyard 3 and 5 and Stowaway 5, without being the stop | no way out |
| Shipyard 4 and Stowaway 2, alternating the levers without thinking | never opens |
| The same two, hitting switches at random and at any moment (200 games each, 25 hits) | 6 and 10 games open, none in fewer than 16 hits |
| Stowaway 3, when `A` works | from 5 to 10 s after releasing it, and again every 12 s; at any other moment the Gummy explodes (measured every half second) |
| Stowaway 4, when you can leave | from 2 s after releasing it |
| Stowaway 5, when `A` works | from 3 to 19 s after releasing it; without the Crusher on the plate, never |
| The hollow iceberg, jumping back from the floe | 10 of 10 at 60 and 20 FPS |
| The same, dropping from the top and turning back | 5 or 6 of 10; the others fall in the water |
| From the water, swimming with a fixed rhythm for 8 s | 4 to 9 of 10; or swim on to the next shore, as today |
| Today's puzzle rooms, with the magnet in the code | their 760 checks pass |

**What the measuring changed:** room 4 of the Shipyard was a crane with one Crusher, and hitting the two levers in turns solved it. Tens of millions of random layouts later, the one with two
Crushers and four magnets is the simplest that thinking solves and mashing does not. Room 2 of the Stowaway comes from the same search.

**6-2:** `level_solve` reaches the secret exit from the foot and from the top of the iceberg. It cannot play the whole level, because it does not ride floes (it failed the same way before), and the level
has no bots. The hollow is also a new place to hide in hide-and-seek.

**Changed while building (0.6.74):**
- **Shipyard 1 and 5 are not exactly the ones drawn above.** Launching the Crusher at a wrong height hit the player who had just hit the Activator (1 of 3 health), in room 1 with the most natural first
  try. Room 1: `B` is now next to `A`, both hit from the floor (row 8, columns 9 and 7), and a ledge at (2,10) stops the Crusher two tiles below the magnet. Room 5: a ledge at (28,10), the same. The idea
  and the steps are the same.
- A Crusher on its way stops in the middle of a tile if a player gets in front of it, waits, and then finishes only that tile. Before, whoever jumped into the last gap lost a life.
- After a launch the magnet waits its half second again before calling it back.
- The Crusher that no Activator launches shows a nut instead of an arrow, so that it is clear what it is made of and that nothing launches it.
- The hollow iceberg has a back wall of ice bricks: with the sky behind it did not look like an inside.
- One more loop sound: the magnet hums only while it is calling somebody. Always on, five magnets in a room would never be quiet.

**For the user to judge:** whether it is clear which magnets are on and what each one calls, whether the merry-go-round is a good challenge or too much, and whether the ferry (Shipyard 2) is fun to ride.
