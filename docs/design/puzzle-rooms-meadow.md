# Puzzle rooms, step 4, island 1: the Meadow's two levels (2026-12-25)

**Status: approved by the user (2026-12-25) and built in 0.6.67 ([plan](puzzle-rooms-plan-4.md)); to be played by the user.** Part of step 4 of [puzzle-rooms](puzzle-rooms.md); the ladder of all
islands is in its § 8. The rules of every object used here: [puzzle rooms today](../gameplay/puzzle-rooms.md).

## Why and what

The first puzzles of the story. The user (2026-12-25): difficulty must climb, "relatively simple, as an introduction" on the first
islands, with more difficulty and new objects later. The two Fortress levels are good but sit on island 4, so they stay there, to be
lengthened later, and the Meadow gets its own easier pair.

- **Goals:** learn the Crusher and the trail Gummy with nothing else on screen; each room adds ONE thing; no text gives the solution.
- **Not here:** new object types, plates, boxes, belts, arrows, retractable spikes, two Crushers (they arrive on later islands).
- **It fails if** a player who has just finished 1-3 gets stuck, or a room can be crossed without its puzzle.

## Approaches

| | Trade-off |
|---|---|
| **New pair for the Meadow; the Fortress one is extended later (CHOSEN by the user)** | two more small levels, a clean curve |
| Move the two Fortress levels to island 1 | least work, but factory levels in a meadow, five rooms as an introduction, and pieces whose ids say `fortaleza` |
| Make the Fortress pair harder now and the Meadow later | the player still meets puzzles for the first time on island 4 |

## Getting there: 1-3, Switch Woods

`bosque_interruptores` already teaches both moves needed (its sign `tut.bump`; the ground pound comes from 1-2). Its gate needs three
Activators, and one is inside the hollow tree (63, 10): EVERY player passes there.

- A small **tree house** to the right of the perch that holds the star (78, 6): bark, open on the left, `secret_exit` inside, in plain sight.
- An **important sign** by the hollow tree's Activator: the camera shows the tree house for a moment. Text idea: "Somebody
  has built a little house up there. It has a keyhole for a door."
- The user edits this level by hand: only new cells in the empty sky and the sign. Nothing existing changes. (Built at columns 82-86,
  rows 2-5, with the wall on the LEFT and open on the right, plus a leaf step at 89-91, row 7: open on the left, a double jump
  from the perch ended the level by accident.)
- The first level opens through the exit, the second by finishing the first, as in the Fortress. Both on a new islet south-east of the Meadow.

## Level 1: "El Corral del Aplastador" / "The Crusher's Pen" (`corral_aplastador`)

`R` reset, `A` Activator, `>` `^` Crusher and where it charges, `X` cracked wall, `=` drop-through platform.

**Room 1, launch it.** Hit the Activator: it charges and opens the way. Nothing to prepare.
```
 1 ##################
 2 .................#
 8 .................#
 9 ....A............X
10 .................X
11 .R.....>.........X
12 ##################
```
**Room 2, put it in its place.** It charges UP. Push it 4 to 6 tiles until it is under the cracked ceiling, launch, climb through the hole.
Launched too early it ends against the slab, where it cannot be moved: the first use of the reset button, which its sign mentions.
```
 1 ####################
 2 ...................#
 5 ...................#
 6 ##########XXX###...#
 7 ...............#...#
 8 ..........===..#...#
 9 ...A...........#....
10 ..........===..#....
11 .R....^........#....
12 ####################
```
**Room 3, sideways and up.** The wall is high and there is a pillar right over the Crusher. From the platform, push it one tile right; from the
floor, bump it up twice; launch. Other orders also work (launching it first makes the sideways move); all of them need the two bumps.
```
 1 ######################
 2 ......#..............#
 5 ......#..............#
 6 ......#..............X
 7 ...A..#..............X
 8 ......#..........====#
 9 ......>.#............#
10 ..====..........==...#
11 .R...................#
12 ######################
```
(Built with the pillar one row shorter, rows 2-7: at 20 FPS it stopped whoever was pushing.)

## Level 2: "El Paseo del Gummy" / "The Gummy's Stroll" (`paseo_gummy`)

The Gummy walks above, the player works below. `A` releases it, `o` its burrow, `|` gate or exit door, `T` pop block (a trampoline inside).

**Room 1, clear its way.** `B` opens the gate, `A` releases it. Forgetting the gate shows that it explodes, that nothing is lost and that it comes back.
```
 6 ...........|.......#
 7 ..g........|....o..#
 8 ####################
 9 ....A....B.........|
11 .R.................|
12 ####################
```
**Room 2, give it a jump.** A step it cannot climb. Bump the pop block from below, release it.
```
 5 .................o...#
 6 ..........############
 7 ..g.......############
 8 ########T#############
 9 ....A................|
11 .R...................|
12 ######################
```
**Room 3, which ones?** A gap, a gate and a step, with THREE pop blocks: the middle one throws it into the ceiling spikes (`v`), so it must stay in, or be
put back with another bump. Out: first and third. Open the gate with `B`, release it.
```
 4 ..............######...........#
 5 ..............vvvvvv.........o.#
 6 ....................|....#######
 7 ..g.................|....#######
 8 ########T..####T#######T########
 9 ....A..............B...........|
11 .R.............................|
12 ################################
```

## The rest (builder's calls, the user can change them)

- 3 rooms each; no enemies, no stars; `modes: []`; grass, dirt, bark and leaf platforms; daytime; the Meadow's music; `parTime` 150,
  `timeLimit` 1800; one important sign per room that shows the exit or the burrow.
- **Prize:** `pieza_pradera_1` and `pieza_pradera_2`. The picture: the Crusher and the Gummy under an oak. Its card goes before the Fortress's.
- The two test levels in Free Play stay as they are.
- **Checks:** each room's solution with real input, also after launching or releasing too early and at 20 FPS; `level_solve EXPECT=no` whole and room by
  room; the exit reachable in 1-3 and its normal goal and seals unchanged; the piece given once. No protocol change (no new types).
- The positions come from the measured rules (one tile per push, bumps with 2 to 4 free rows, a trampoline of 1.5 lands 3 columns ahead). The
  step of level 2 was calculated first and then measured: it works at 60 and 20 FPS.

**For the user to judge when built:** whether the rooms explain themselves, whether three are enough, the looks and the tree house.
