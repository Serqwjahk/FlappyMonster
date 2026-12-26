# Puzzle rooms, step 4, island 8: the Starway's two levels (2026-12-26)

**Status: APPROVED by the user on 2026-12-26 (approach A) and BUILT in 0.6.77** (plan: [puzzle-rooms-plan-11](puzzle-rooms-plan-11.md)). Part of step 4 of [puzzle-rooms](puzzle-rooms.md); the ladder is in its § 8. The pair before it: [the Caves](puzzle-rooms-caves.md). Rules of every
object today: [puzzle rooms](../gameplay/puzzle-rooms.md), [gravity](../gameplay/gravity.md).

## Why and what

The ladder gives the Starway **gravity zones and Beep Blocks**, six rooms per level. Both exist already: the zones in the Crystal Caverns and the Red Caldera, the blocks all over this island. Here they meet the Crusher and the Gummy. The
magnets taught "decide where it stops"; the Starway teaches **"decide when"**.

- **Goals:** one new idea per room, the last room mixes them; a mistake costs a walk, a wait or a reset, never a life.
- **From the beta testers (the magnets):** no rule that has to be explained, and none that behaves differently at different moments. What you see must be what happens.
- **From the user's lesson (the Press, room 7):** other ways of solving a room are impossible, or cost the reset, and the signs hint at the rule, never at the steps.
- **Not here:** magnets and echoes together with the zones (they wait for the Final), and upside-down gravity.
- **It fails if** you cannot tell by looking which way the air pushes, if a room asks for a perfect press, or if it can be passed by hitting everything.

## Approaches

| | Trade-off |
|---|---|
| **A. The Crusher goes where the stardust goes (RECOMMENDED)**: up in light air, down in heavy air | the zones already show which way with their dust, so there is nothing to explain. A new rule for the Crusher, on top of the movement of the magnets |
| B. The zones as they are: only you, the Gummy and the boxes feel them | almost free, but a Crusher hanging still in heavy air looks like a bug, and seven of these rooms disappear |
| C. Upside-down gravity: you walk on the ceiling | spectacular, and a project of its own: the player, every enemy, the camera and the online mode |

## The new rule: it goes where the dust goes

- In a **light** zone the dust rises, and a Crusher rises with it. In a **heavy** zone the dust falls, and it sinks. Outside, it floats as always.
- It stops against something solid, or in the first tile outside the zone, and there it floats again.
- It moves like with a magnet: a gentle start, then faster (one tile in half a second, five in a second and a half). It pushes you aside without hurting.
- `A` still launches it in the direction of its arrow. A launch is stronger than the air, and when it ends the air takes it again.
- **A zone can have an Activator** that turns it over, light to heavy and back. You see the dust change direction.
- **(my call)** A crystal that turns solid with a Crusher inside does not hold it: it can still leave. The same happens to you today.
- The Crusher is the only thing that changes. No level in the game has one in a gravity zone today, so nothing already published behaves differently.

**The beat.** These levels use *Starway*, the theme of 8-4: the colours swap every 4 seconds and three beeps warn before each change, as in the rest of the island. In every room with timing the right moment is around the second beep.

## Getting there: 8-3, The Observatory

Earlier ways in: a tree house, a hut, a ledge under the path, a fake wall, an old cable car, a hollow iceberg and a flooded chamber. This one is **the big telescope**.

You climb "the telescope tower" and on the roof there is only a tiny one. Now there is a real one too: a huge tube sticking out of the roof to the left, while the way on is to the right. The tube is hollow. `o` exit, `n` the new sign,
`h` the hole you come up through, `1` the pink bridge of the way on.
```
       6         7         8
   67890123456789012345678901234567
 2 ############....................
 3 #.o.............................
 4 #.o.....n.......................
 5 ############....................
 6 ............##hhh###########1111
 7 ............##hhh###########....
```
- In the prototype it is made of bricks, and the exit can be seen from the roof. The real one is drawn as one big brass telescope in front of the tube, and its inside shows only when you are in it. *(Built: with a hatch at the far end, the door the sign talks about.)*
- The sign is important, single player only, and goes last in the list of objects (saves remember lives by position). Text idea: "Somebody left it pointing at a door."
- Only empty sky is used. The way on, the stars and the checkpoints do not change.

## Level 1: "Las Esclusas Estelares" / "The Star Locks" (`esclusas_estelares`)

`R` `r` reset, `A` launches, `C` turns the air over, `E` opens the exit, `P` one-use plate, `T` `U` `V` Crushers, `'` light air, `,` heavy air, `1` pink crystals, `2` cyan crystals, `X` cracked wall, `D` exit door, `=` drop-through platform.

**Room 1, it goes where the dust goes.** The obvious column, on the right, has a roof halfway up. Jump over the Crusher and push it the other way: it rises to the top of the tall column, and there `A` launches it into the wall.
```
 1 ########################
 2 #......................#
 3 #......................X
 4 #......................X
 5 #.....'..........#######
 6 #.....'......###########
 7 #.....'..==..###########
 8 #.....'......'..########
 9 #.....'..==..'..########
10 #..A..'......'..########
11 #.....'......'..########
12 #R....'...T..'..########
13 ########################
```
**Room 2, count how many go underneath.** The shaft is heavy: what you push in sinks, and piles up. The corridor starts at the third from the bottom, and only one of the three is launched by `A`: it has to go in last.
```
 1 ########################
 2 #......................#
 3 #..A...................#
 4 #......................#
 5 #R....T....,....U..V...#
 6 ###########,############
 7 ###########,############
 8 ###########,############
 9 ###########,...........X
10 ###########,.........r.X
11 ###########,############
12 ##########r,############
13 ########################
```
**Room 3, the locks.** The Crusher crosses a pink lock and a cyan one, and they are never open together. It has to be in between when they change, about half a second. Just before the cyan one there is a hole of heavy air:
if it has to stop there, it sinks.
```
 1 ############################
 2 ############################
 3 ##T....1..........,2.....E##
 4 ##################,#########
 5 ##################,#########
 6 ############################
 7 #..........................#
 8 #..........................#
 9 #....A.....................D
10 #..........................D
11 #R.........................D
12 ############################
```
**Room 4, the siding.** Two in a line, and the one you need under the crack is the one behind. Put the first one in the column and turn the air over with `C`: it rises, comes out at the top and stays there. The road is free.
```
 1 ########################
 2 ########################
 3 ########################
 4 #.............##########
 5 #.............##########
 6 #.............##.......#
 7 #...........,.##........
 8 #...........,.##........
 9 #...........,.#####X####
10 #.A.C.......,.......####
11 #...........,......=####
12 #R.....U..T.,.......####
13 ########################
```
**Room 5, two shafts, one shot.** The crystals let them down one floor per phrase. One has four floors to go and the other two, and the plate `P` launches both, once. The one with the long way down has to leave two phrases earlier.
```
 1 ##########################
 2 #........................#
 3 #......................P.#
 4 #R..U..,.....T..,....#####
 5 #######,########,#########
 6 #######1########1......X.D
 7 #######,########,...r..X.D
 8 #######2########2#########
 9 #######,########,#########
10 #######1##################
11 #######,..............E###
12 #######2##################
13 #######r##################
14 ##########################
```
**Room 6, everything.** The whole hall changes with `C`. One of them has to be the stop of the other: with light air both go up to the ceiling, `A` sends the first along it until it hits the second, and `C`, on the beat, drops it on the
pink crystals while they are there. From that height, `A` breaks the wall.
```
 1 ########################
 2 #......................#
 3 #......................#
 4 #......................#
 5 #......................#
 6 #......................X
 7 #......................X
 8 #.........111..........#
 9 #......................#
10 #.A......C.............#
11 #......................#
12 #R.......U.............#
13 ####.T.#################
14 ########################
```
(In room 6 the whole hall is heavy air at the start; it is not drawn.)

## Level 2: "El Gummy Astronauta" / "The Astronaut Gummy" (`gummy_astronauta`)

`g` the Gummy, `B` lets it go, `o` its burrow (it opens the exit `D`), `t` trampoline, `i` block that hides one, `b` belt, `q` plate, `}` `{` arrows, `^` `v` spikes. The rest, as above.

**Room 1, the moon jump.** In light air a trampoline throws the Gummy eight tiles instead of four. Three blocks hide one: only one of them drops it on the islet, where the next trampoline is.
```
 1 ############################
 2 #..........................#
 3 #..........................#
 4 #..........................#
 5 #..........................#
 6 #..........................#
 7 #..........................#
 8 #..........................#
 9 #.g.............t........o.#
10 #######i#i#i^^###^^^^#######
11 #...........##########.....#
12 #...B......................D
13 #..........................D
14 #R....#######..............D
15 ############################
```
**Room 2, turn it over halfway.** Heavy air for the low ceiling, light for the wide pit, heavy again for the second ceiling. Three hits of `C`, each one while the Gummy is between two jumps.
```
 1 ##################################
 2 #...............................##
 3 #....#######.............#########
 4 #....#######.............#########
 5 #....vvvvvvv.............vvvvvvv.#
 6 #................................#
 7 #................................#
 8 #................................#
 9 #.g....t.........t.........t...o.#
10 ########^########^^^^^^####^######
11 #.......#.......########...#.....#
12 #...B...C........................D
13 #................................D
14 #R...............................D
15 ##################################
```
**Room 3, on the beat.** Pink, cyan and pink, seven tiles each: the Gummy walks nearly nine per phrase. If it leaves just before the pink ones light up, there is always floor under its feet.
*(Built with a one-use plate `P` on a plank instead of `B`, here and in rooms 4 and 6: the review saw that hitting `B` without stopping always ended up right. A miss now costs the reset.)*
```
 1 ###################################
 2 #.................................#
 3 #.................................#
 4 #.................................#
 5 #.g.............................o.#
 6 ####1111111##2222222##1111111######
 7 #...^^^^^^^^^^^^^^^^^^^^^^^^^.....#
 8 #...#########################.....#
 9 #.................................#
10 #...B.............................D
11 #.................................D
12 #R................................D
13 ###################################
```
**Room 4, the floors take turns.** Now it falls one floor per phrase. One lever turns both arrows, and each floor needs its own: a hit on the way there and another on the way back.
```
 1 ############################
 2 #.............#............#
 3 #.............#............#
 4 #.g...........#............#
 5 ####1111111111##############
 6 ####^^^^^^................##
 7 ##########.........}......##
 8 ##########2222222222222222##
 9 #..........................#
10 #.o........{............^^^#
11 ############################
12 #..........................#
13 #...B...A..................D
14 #..........................D
15 #R.........................D
16 ############################
```
**Room 5, hold it for me.** The Gummy walks on the spot, against the belt, on a plate that keeps the air of both columns light: that is how you climb. Up there `A` turns the belt round. When it leaves the plate, the air turns heavy and
your Crusher sinks into the hole it has to cross.
```
 1 ##############################
 2 #...............A...##########
 3 #...................##########
 4 #...........,,,,.T.,##########
 5 #...........,,,,###,##########
 6 #...........,,,,###,##########
 7 #...B.......,,,,###,##########
 8 #...........,,,,###,##########
 9 #R..........,,,,###,##########
10 ###################,##########
11 #..................,.........D
12 #.gq...............,...r.o...D
13 ####bbb############,##########
14 ##############################
```
**Room 6, everything.** `C` changes the Gummy's air and the air below, which are always opposite. The first pit needs light air above; the low ceiling needs heavy air, and that same hit lifts the Crusher you left under the gap. And the
crystals at the end ask for the right moment to set off.
```
 1 ###################################
 2 #.................................#
 3 #...................#######.......#
 4 #...................#######.......#
 5 #...................vvvvvvv.......#
 6 #.................................#
 7 #.................................#
 8 #.................................#
 9 #.g...t..............t..........or#
10 #######^^^^^#######.##^#1111111####
11 #.....#######,,,,,,,,.##^^^^^^^#..#
12 #...B...C....,,,,,,,,..#########..D
13 #............,,,,,,,,.............D
14 #R...........,,T,,,,,.............D
15 ###################################
```
(Light air, not drawn: rooms 1 and 2, all of the Gummy's side from column 5; in room 6, the same down to row 9.)

## The rest (builder's calls, the user can change them)

- No enemies, no stars; `modes: []`; `parTime` 330 both, `timeLimit` 1800; one important sign per room that shows the exit or the burrow, never the solution. The one of room 1 says the rule: "Up here, everything goes where the stardust goes."
- **Looks:** star crystal and nebula rock, always at night but with full light, so that every colour can be told apart. Level 1 has gauges, lock wheels and moored buoys at the back; level 2, a launch pad and little flags. **Narrow columns get
  denser dust**, because in the prototype it is hard to see there, and a Crusher nobody launches shows a grain of dust instead of an arrow.
- **Sounds:** a soft whoosh when the air turns over, and another when it takes a Crusher.
- **Prize:** `pieza_estelar_1` and `pieza_estelar_2`. The picture: the Gummy in a fishbowl helmet, bouncing on a grumpy Crusher that floats in front of the Moon.
- **Checks:** those of the Caves (real input, after a reset, at 20, 60 and 144 FPS, the rooms in a row), random play in every room, and every room already built still behaves the same.

## Measured with a throwaway copy (2026-12-26)

The rule in the real game and the twelve rooms played with real player input. Preview, undecorated: `~/FlappyMonster_pruebas/puzles_estelar/vista_previa.png`.

| | Result |
|---|---|
| The twelve rooms, played to the end | 12 of 12 at 20, 60 and 144 FPS, without losing a heart |
| Every room with its exit closed, counting crystals, spikes and platforms as open | 12 of 12 have no other way out: only the wall or the door |
| Locks 1, 2, 4, 5 and 6, random play (120 to 200 one-minute games each) | never passed |
| Locks 3 | passed only by launching in its moment, 0.85 s out of every 8 |
| Astronaut 1, all the combinations of blocks | only the middle one, with or without the one after it |
| Astronaut 2, with 0, 1, 2 and 3 hits | only with the three |
| Astronaut 3, 4 and 6, moment to set off | 1.0, 0.9 and 1.0 s out of every 8 |
| Astronaut 5, how long you can take to push the Crusher after hitting `A` | 2 s. Pushing it before hitting `A` also works, and then there is no hurry |
| Astronaut 6, without the Crusher, without `C`, or with `C` too early | never, whatever the moment |
| The way in, from three places of the tower | 3 of 3 |
| Today's puzzle checks with the rule in the code | 1181 of 1182 pass. The other one asks what a zone without an Activator obeys, and is answered when building |

**What the measuring changed**
- Two launchers were too close to their Crusher and a sensible first try cost a heart (Locks 4 and 5). They were moved away.
- In Astronaut 1, 2 and 6 the spikes had nothing under them and hurt you from below. Now they have rock.
- Astronaut 1 could be passed with the last block too, and its blocks asked for a perfect double jump at 20 FPS. The islet moved, and there is a step under them.
- Astronaut 4 let the Gummy fall straight to the burrow when it set off at the wrong moment.
- **Five more reset buttons**, in places you can fall into: the shafts of Locks 2 and 5, the corridor of Locks 5, the end of the lane in Astronaut 5 and the top of Astronaut 6.

**Not checked in the throwaway copy** (all of it when building): the rooms in a row after a messy try, a player squeezed by a Crusher that the air moves, several zones that overlap, the Free Play and online side of the Observatory with the
telescope, and an independent review.

**For the user to judge:** whether the dust is enough to understand the rule, whether Locks 5 and 6 and Astronaut 6 are a good challenge or too much, whether waiting for the beat is fun, and whether the telescope is too hidden or too easy to
see. And one thing I am not sure about: in Astronaut 3 one press in eight is right by pure luck, so it can be passed by trying again and again.
