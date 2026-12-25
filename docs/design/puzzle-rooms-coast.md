# Puzzle rooms, step 4, island 2: the Coast's two levels (2026-12-25)

**Status: PROPOSED, waiting for the user's approval. Nothing is built.** Part of step 4 of [puzzle-rooms](puzzle-rooms.md); the ladder is in its § 8. The pair
before it: [the Meadow](puzzle-rooms-meadow.md). Rules of every object: [puzzle rooms today](../gameplay/puzzle-rooms.md).

## Why and what

The ladder gives the Coast **plates and boxes as weights** (Crusher level) and **arrows** (Gummy level), four rooms each. The Meadow taught
"put it in place, then launch". The Coast teaches "you cannot be in two places": something must stay behind doing your job.

- **Goals:** one new idea per room, the last room mixes them; a mistake costs a walk or a reset, never a life.
- **Not here:** two Crushers, grates, retractable spikes (Jungle); belts, corner blocks (Fortress). No new object types.
- **It fails if** a room can be crossed without its idea, or if the player waits with nothing to do.

## Approaches

| | Trade-off |
|---|---|
| **Weights for the Crusher, arrows for the Gummy (RECOMMENDED)** | follows the approved ladder; every object already exists and is tested |
| Add water as a mechanic (tides, floods) | very Coast, but a room's reset does not restore floods, and it is a new system in an early island |
| Reuse rooms of the Fortress, simplified | quick, but island 4 would then feel repeated |

Water is here as scenery and as a harmless pit: whoever falls in swims out.

## Getting there: 2-1, Bounce Beach

2-4 already leads to the Mega Crabby, and a level can only lead to one secret. 2-1 has free sky over its big wooden pool.

- A **lifeguard hut** on stilts, high above the checkpoint of the pool (columns 86-90, rows 2-5), with `secret_exit` inside.
- Lesson of the Meadow: **its wall is on the left and it opens on the right**, away from the way forward. You come back to it from the wooden
  walkway over the pool, by one new step (92-93, row 7).
- An **important sign** by the checkpoint shows it (single player only). Text idea: "The lifeguard has gone for lunch. Who
  puts a keyhole on a hut with no door?"
- Only empty cells: the user edits this level by hand. The second level opens by finishing the first, on a sand islet.

## Level 1: "El Muelle del Aplastador" / "The Crusher's Pier" (`muelle_aplastador`)

`R` reset, `A` launches, `>` `^` Crusher and where it charges, `b` box, `p` plate, `X` cracked wall, `|` gate or door, `~` water, `=` drop-through platform.

**Room 1, leave something in your place.** The plate opens the door only while something is on it. Push the box onto it. No Crusher yet.
```
 1 ####################
 8 ...................#
 9 ...................|
10 ...................|
11 .R....b.....p......|
12 ####################
```
**Room 2, the weight is up there.** The box rests on a cracked shelf. Push the Crusher under it, launch it up: the shelf breaks and the box
falls. The plate is in a pit under a low roof, so the box drops in, but the Crusher floats over it and cannot be used as the weight.
```
 1 ########################
 7 ........#b.#...........#
 8 #########XXX############
 9 ....A........#######...|
10 .......................|
11 .R...^.................|
12 ################p#######
```
**Room 3, hold the gate for it.** The Crusher's way is closed by a gate, and its plate is far from the Activator. Box on the plate, then launch.
Launched too early it only stops at the gate: put the box in place and launch it again.
```
 1 ########################
 8 .................#.....#
 9 ....A............|.....X
10 .................|.....X
11 .R...b...p...>...|.....X
12 ########################
```
**Room 4, everything has its weight.** The box holds the gate, and the Crusher must fly over the water and rest on the far plate. It starts too
high: pound it down two rows. But the box has to pass under it FIRST; lowered too soon, it blocks the way.
```
 1 ################################
 8 ..................#............#
 9 ....A....>........|............|
10 .........=........|............|
11 .R...b.........p..|......p#....|
12 ###################~~~~~########
13 ###################~~~~~########
```

## Level 2: "El Rumbo del Gummy" / "The Gummy's Course" (`rumbo_gummy`)

The Gummy walks above, the player works below. `A` releases it, `B` turns the arrow linked to it, `{` `}` arrow left or right, `o` burrow, `p` plate
(stays pressed), `T` pop block with a trampoline, `|` gate or door.

**Room 1, turn it round.** The arrow points at the spikes and the burrow is behind the Gummy. Turn the arrow, release it.
```
 2 ......................#
 6 .....................v#
 7 ..o....g......}......v#
 8 #######################
 9 ........A.....B.......|
11 .R....................|
12 #######################
```
**Room 2, change your mind on the way.** The gate of its burrow opens with a plate that only the Gummy can reach, at the far end. The first arrow
must let it pass and then send it back. Between the two arrows it walks back and forth for as long as you need, so there is no hurry.
```
 5 ....#.......................#
 6 ....|.......................#
 7 ..o.|...g......}.....p..{...#
 8 #############################
 9 .........A.....B............|
11 .R..........................|
12 #############################
```
**Room 3, the way it falls.** With the trampoline out it flies over the gap; coming back it falls through it, moving left, down to
the burrow on your floor. Without the trampoline it falls moving right, into the door.
```
 7 ..g............}.....#
 8 #######T..############
 9 ....A..........B.....|
10 .....................|
11 .R.o.................|
12 ######################
```
**Room 4, all of it.** Out over the gap, across the first arrow, onto the plate, back, and down through the gap. The low gate in front of the burrow
opens with the plate; you can hop over it, the Gummy cannot.
```
 7 ..g..........{.....p..{...#
 8 #######T..#################
 9 ....A........B............|
10 ..........................|
11 .R.o.|....................|
12 ###########################
```

## The rest (builder's calls, the user can change them)

- No enemies, no stars; `modes: []`; sand, wood, palms and water, daytime; the Coast's music; `parTime` 200, `timeLimit` 1800; one important sign
  per room that shows the exit or the burrow, never the solution.
- **Prize:** `pieza_costa_1` and `pieza_costa_2`. The picture: the Crusher and the Gummy on the beach, under a palm.
- **Checks:** those of the Meadow (each solution with real input, too early, at 20 FPS, `EXPECT=no` whole and by rooms), plus: the Crusher or
  the player used as the weight does not open a door that can be reached in time, and no jump going forward touches the hut's exit.

## Measured before drawing (throwaway test, 2026-12-25)

- The box rests on the cracked shelf, survives a fall of 4 rows and lands with room behind it to push. From 7 rows it breaks.
- With a step down instead of the pit, the box ends against the step and nobody can get behind it, and the Crusher could be the weight: discarded.
- The Crusher charges over water and stops on a plate, which stays pressed.
- An arrow turned while the Gummy walks between two of them works; so do the flight over the gap and the fall back to the left.
- A gate one tile high stops the Gummy and not the player.
- Not measured yet: rooms 3 and 4 of the Pier as a whole.

**For the user to judge in this proposal:** the lifeguard hut, whether four rooms are right, and whether room 4 of each level sounds fun.
