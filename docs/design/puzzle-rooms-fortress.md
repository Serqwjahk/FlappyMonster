# Puzzle rooms, step 4, island 4: the Fortress gets longer (2026-12-25)

**Status: APPROVED by the user on 2026-12-25 and BUILT in 0.6.71 (Press 7 changed in 0.6.72), played by the user the same day ("all good")** ([what it does](../gameplay/puzzle-rooms.md#the-levels-of-the-fortress); plan: [puzzle-rooms-plan-7](puzzle-rooms-plan-7.md)). Part of step 4 of [puzzle-rooms](puzzle-rooms.md); the ladder is in its § 8. The pair before it:
[the Jungle](puzzle-rooms-jungle.md). What the two levels have today: [the levels of the Fortress](../gameplay/puzzle-rooms.md#the-levels-of-the-fortress).

## Why and what

The Fortress already has its two levels, five rooms each, played by the user ("quite good"). The ladder says to make them longer when the island's turn
comes, with the **corner block** (Crusher level) and **belts** (Gummy level). The user's words for the corner block: place them so that a launched Crusher
turns at every corner and reaches its goal, after having built the path. The Jungle taught "one thing sets off another". The Fortress teaches
**"build the road, then let the machine run"**.

- **Goals:** two new rooms per level, seven in all; the first shows the new idea, the second is the hardest of its level; a mistake costs a walk or a
  reset, never a life.
- **Not here:** twin Crushers (Mountains), magnet (Frozen Coast), any change to rooms 1 to 5.
- **It fails if** a room can be crossed without its idea, or if the Gummy's rooms become a race.

## Approaches

| | Trade-off |
|---|---|
| **A. Rooms 6 and 7 at the end of each level (RECOMMENDED)** | nothing already played moves, the rooms the user edited by hand are not touched, and the hardest comes last |
| B. New rooms in between, by difficulty | a finer slope, but it moves rooms edited by hand and changes their numbers |
| C. A third level only for the corner block | more rooms, but the island would have three levels and three pieces, unlike the others |

## The new rule: the corner block (new object `corner`)

- You move it like a Crusher: bump it up, pound it down, push it sideways with your feet at its height. It has no gravity.
- It has **two open mouths**, drawn on it: `└` up and right, `┘` up and left, `┐` down and left, `┌` down and right. A launched Crusher that goes in
  through one comes out through the other and goes on.
- **(my call)** Its closed sides are a wall. If there is something solid right after the way out, the Crusher stops before going in.
- **(my call)** It does not turn round: each one is placed in the level with its shape, so the question is always "where", never "which way".
- **(my call)** The Crusher's arrow does not change: launched again, it leaves in its own direction. In a closed loop it stops instead of going round for ever.
- It works in the editor like any other object. A new type means `Protocol.VERSION` + 1.

**Belts** exist already and need nothing new: they carry boxes and the walking Gummy, and their Activator reverses them.

## Level 1: "La Prensa Abandonada" / "The Abandoned Press" (`prensa_abandonada`), rooms 6 and 7

`R` reset, `A` Activator, `>` `^` `v` Crusher and where it charges, `X` cracked wall or floor, `=` drop-through platform.

**Room 6, it only knows how to fall.** The Crusher hangs out of reach and charges down; the exit is on the right. Push the corner to the end of the
platform and one more tile, so that it hangs under the Crusher; pound it down three rows (the step and the pillar leave only row 10 free), and hit `A`.
```
 1 ########################
 2 #................#.....#
 3 #...........v....#.....#
 4 #................#.....#
 5 #................#.....#
 6 #................#.....#
 7 #........└.......#.....#
 8 #.......====.....#.....#
 9 #..A.............#.....X
10 #....==................X
11 #R.............#.......X
12 ########################
```
**Room 7, the whole road.** The plate `p`, which works only once, launches both Crushers. The one below opens the cracked floor; the one above goes right, down through the hole and
right again to the exit. Push the lower Crusher under the crack; push the lower corner under the crack too, but in another column; push the upper corner
over that same column and bump it up one row, in line with the upper Crusher. Then step on the plate.
```
 1 ##############################
 2 ####.........................#
 3 #.>..........................#
 4 ####..........┐..............#
 5 #...........===========......#
 6 #............................#
 7 #p.........########XXX########
 8 ###.....===.#................#
 9 #...........#..└.............X
10 #....===.....=========...#...X
11 #R........^..............#...X
12 ##############################
```

## Level 2: "Línea de Montaje" / "Assembly Line" (`linea_de_montaje`), rooms 6 and 7

`g` Gummy, `o` burrow, `M` spikes out, `D` gate or door, `p` plate, `q` small box, `<` belt and where it runs at first, `%` grate, `P` pop block with a
trampoline. The Gummy's floor is two rows higher than in rooms 1 to 5, so that you have room to work below.

**Room 6, the belt does your job.** Three plates and only one of you. `A` releases the Gummy and turns the belt. Leave the box at the start of the belt
(it waits there, because the belt pushes it against the block), hit `A` and run over the duct to the last plate: the box rides through the duct and hides
each pair of spikes just when the Gummy arrives, and you hold the gate.
```
 1 ##############################
 2 #......................#.....#
 3 #......................#.....#
 4 #......................D.....#
 5 #.g..........M......M..D..o..#
 6 ##############################
 7 #............................#
 8 #............................#
 9 #...A........................D
10 #..........##########........D
11 #R.....q#..%..p..p..#.....p..D
12 #########<<<<<<<<<<<##########
```
- The grate at the mouth of the duct lets the box in and keeps you out: you cannot ride the belt instead of the box.
- If the Gummy explodes, the next hit on `A` brings the box back and the one after that is a good try again. Or use the reset.

**Room 7, the brake.** `A` releases the Gummy. On its way it steps on a plate that opens the door below, and then it walks against a belt as fast as
itself: it marches on the spot for as long as you want. Meanwhile, put the box on the long belt and open the trampoline. `B` turns both belts at once: the
Gummy shoots off, jumps the gap, and the box reaches the plate that hides the last spikes.
```
 1 ####################################
 2 #..................................#
 3 #..................................#
 4 #..................................#
 5 #.g....p....................M...o..#
 6 ###########<<<<<###P.###############
 7 #.........#........................#
 8 #.........#........................#
 9 #...A.....D....................B...D
10 #.........D.....#############......D
11 #R........D.q#..%...p.......#......D
12 ##############<<<<<<<<<<<<<<########
```
- Hitting `B` again takes the box back to the start and brakes the next Gummy.

## The rest (builder's calls, the user can change them)

- **How they are added:** a script that only writes new columns after room 5 and moves the finish. Rooms 1 to 5 stay tile by tile as they are, and a test
  compares them with today's. Lengths: the Press 128 → 182 columns, the Line 138 → 204.
- **`parTime`:** the Press 5:00 → 7:00, the Line 5:30 → 7:30. The time limit stays at 30 minutes.
- **Records:** the best TIME already saved for these two levels, and its ghost, are forgotten: a five-room time could never be beaten. The grade, the
  points, the piece and everything open stay.
- The way in, the prize and the map do not change. One important sign per new room, on the exit or the burrow, never on the solution.
- **Looks:** the corner block is a riveted iron box with two mouths and a bent groove between them. New sprite, and one new sound for the turn.
- **Checks:** those of the Jungle: every solution with real input, unprepared, after a reset, at 20 FPS, the seven rooms in a row, `EXPECT=no`; plus the
  corner in its four shapes from every side.

## Measured with a throwaway copy (2026-12-25)

Real player input, at 60 and at 20 frames per second. The four rooms are solved.

| | Result |
|---|---|
| Corner: every shape, through both mouths | 8 of 8 come out where they should |
| Corner: from behind; four in a closed loop | it is a wall; the Crusher stops |
| Press 6, corner one row too high, two too high or one too low | the exit stays shut |
| Press 7, nothing prepared, both lower pieces in one column, or the upper corner not bumped | the exit stays shut |
| Press 7, the lower Crusher under either end of the crack | both work |
| Line 6, time to reach your plate from `A` | 4.8 s running from beside the box at 60 FPS; the Gummy needs about 9 s to reach the gate (worked out from its speed) |
| Line 6, spare time of each pair of spikes (as built) | hidden 0.35-0.62 s before the Gummy, harmless 0.30-0.50 s after it |
| Line 7, the brake | in 6 s the Gummy moves a tenth of a tile |
| Line 7, spare time of the last spikes (as built) | 0.40-0.50 s before, 0.43-0.50 s after |
| Line 7 without the box or without the trampoline | the Gummy explodes |
| Trying again after an explosion, without the reset | Line 6: the first hit brings the box back, the second one works. Line 7: `B` brings the box back and brakes the next Gummy; it works |
| Crouching and jumping into the ducts | the grate stops you |
| The puzzle rooms of the other levels, with the corner in the code | their tests pass |

Checked while building: 378 random games in the four new rooms opened no exit and left nobody inside a block, and the seven rooms of each level work one
after another.

**Changed after the review before 0.6.71:** Press 7 opened with both corners pushed to the LEFT of the lower floor (column 11): the upper Crusher came down
there and left along row 9 or 10, with the cracked floor whole and the lower Crusher untouched. Now a wall two rows high closes that side (column 13), the
pillar by the exit is two rows high and the lower corner starts one column to the right. Random players and `level_solve` had not found it: neither pushes a
corner on purpose (`atajo_prensa_7`).

**Changed after the user played it (0.6.72):** the launch of Press 7 was an Activator. Hitting it once to open the floor, lowering the upper Crusher through the
hole by hand and hitting it again solved the room without the lower corner. Now it is a plate that works once (`mano_prensa_7`), and of 380 placements of the
pieces only the 6 that use all four open the exit (`unica_prensa_7`). The sign says what the user had missed: each Crusher breaks only one wall.

**Changed while building:** the first spikes of Line 6 are one column to the left (column 14). With the box fully at rest before the hit, as a calm player
leaves it, they came back out only 0.05 s after the Gummy had passed.

**For the user to judge:** whether Press 7 is a good last room or too many steps, whether it is clear that the box must wait on the belt, and whether
watching the Gummy march on the spot is as funny as it sounds.
