# Puzzle rooms, step 4, island 3: the Jungle's two levels (2026-12-25)

**Status: APPROVED by the user on 2026-12-25 and built in 0.6.70**, played by the user the same day ("all good") (plan: [puzzle-rooms-plan-6](puzzle-rooms-plan-6.md)). Part of step 4 of [puzzle-rooms](puzzle-rooms.md); the ladder is in its
§ 8. The pair before it: [the Coast](puzzle-rooms-coast.md). Rules of every object today: [puzzle rooms](../gameplay/puzzle-rooms.md).

## Why and what

The ladder gives the Jungle **two Crushers in one room and the grate** (Crusher level) and **retractable spikes** (Gummy level), four rooms each. The
user also asked for a **launcher block**: a room so high that one jump is not enough, a block that only fires with a far Activator, and a Crusher that
squashes that Activator while you stand on the block. The Coast taught "leave something in your place". The Jungle teaches
**"one thing sets off another"**.

- **Goals:** one new idea per room, the last room mixes them; a mistake costs a walk or a reset, never a life.
- **Not here:** corner blocks and belts (Fortress), twin Crushers (Mountains), magnet (Frozen Coast).
- **It fails if** a room can be crossed without its idea, if a room is about reflexes and not about thinking, or if the launch feels random.

## Approaches

| | Trade-off |
|---|---|
| **A. Crusher that hits Activators + launcher block in the Crusher level; retractable spikes + grate in the Gummy level (RECOMMENDED)** | everything the ladder promised plus the user's launcher; each level has one new object; the grate fits the Gummy better: it passes, you do not |
| B. The ladder as written: two Crushers + grate in the Crusher level, the launcher in a later island | nearer to the text, but the user's idea waits, and "two Crushers" says little without one setting off the other |
| C. No new objects | cheapest; the island would be the Coast again with other walls |

## The new rules

- **A Crusher hits Activators.** A CHARGING Crusher that ends against an Activator hits it, like your head does. **(my call)** Only charging: not when you
  push or pound it onto one. It must have moved at least one tile, and hitting its own Activator does not launch it again.
- **Launcher block** (new object `launcher`): solid, level with the floor. When its signal changes it fires whoever stands on it, about 10 tiles up,
  with no damage and with their two jumps still unused. Nobody on it: it fires at nothing. **(my call)** It throws the player only, not boxes.
- **Grate** (new object `grate`): the player cannot pass, everything else can: Gummies, Crushers, boxes. **(my call)** The reverse (only the player passes)
  is left for the room that needs it.
- Both work in the editor and online like any other object. New object types mean `Protocol.VERSION` + 1.

## Getting there: 3-2, The Churning River

3-3 already leads to the Queen, and a level can only lead to one secret. 3-1 would be a hut in the sky for the third time. So this one goes
**under your feet**: a stone ledge hidden below the last stretch of the upper path, reached through the crack in it (column 145).
`o` exit, `s` sign, `=` drop-through platform, `+` and `-` blocks of the level's Activator, `~` water. New: `s`, `o`, row 18 (139-145) and the wall at 139.
```
     3         4         5     
11 ............................
12 ..................########..
13 ...............s..########==
14 ======....#######.########..
15 .........+#######.########..
16 ........+..#o.....########..
17 .......+...#o.....########==
18 ......+....######=#...#..-..
19 .....+............#...#..-..
20 ....+.................A..-..
21 ...+.....................-==
22 ..+......................-..
23 ######~~~~~#################
```
- You walk to the left here. To enter, let yourself fall down the crack and walk under the path. The end of the ledge is a
  drop-through platform, so whoever does not want to enter can leave, and the stairs of the Activator lead back up: nobody gets trapped.
- An **important sign** on the path shows it (single player only). Text idea: "Somebody carved a door under this path. Who puts a keyhole where nobody
  looks?"
- Only empty cells: the user edits this level by hand. The sign goes last in the list of objects, because saves remember lives by position.
- The second level opens by finishing the first, on an islet of the Jungle.

## Level 1: "Las Ruinas del Aplastador" / "The Crusher's Ruins" (`ruinas_aplastador`)

You go down into the ruins and are launched up out of them. `R` reset, `A` `B` Activators, `>` `<` `^` `v` Crusher and where it charges, `X` cracked
wall or ceiling, `L` launcher, `|` exit, `=` drop-through platform. Rows that are only air are left out.

**Room 1, it hits too.** The exit opens with `B`, which stands on the floor with a block on top: neither your head nor a ground pound can hit it. The
Crusher is two rows too high: pound it down twice, launch it with `A`, and it hits `B` for you.
```
 1 ######################
 8 #....................#
 9 #...A..>.............|
10 #......==.......#....|
11 #.R.............B....|
12 ######################
```
**Room 2, one launches the other.** `A` launches the first Crusher and `B`, out of your reach, the second, which breaks the floor. But the second one
starts in the way of the first. Put it over the crack AND out of the lane (lower or higher), then one hit does everything.
```
 1 ##########################
 8 #.......................##
 9 #...A..>...v............B#
10 #....============.......##
11 #.R.....................##
12 ###############XXX########
13 #........................|
14 #........................|
15 #........................|
16 ##########################
```
**Room 3, the launcher.** The way out is 9 rows up. `A` launches the Crusher, which must hit `B` at the far end, and `B` fires the launcher. Bump the
Crusher up two rows so that it is in line with `B`, hit `A`, and go and stand on the launcher while the Crusher travels.
```
 1 ############################
 4 #..........................|
 5 #..........................|
 6 #..........................|
 7 #.....................######
 8 #.....................######
 9 #.....................######
10 ##....................######
11 #B....................######
12 ##....................######
13 #..............<..A...######
14 #.....................######
15 #.R...................######
16 ####################LL######
```
**Room 4, everything.** `A` launches both. The first must be under the cracked ceiling (push it along the platform), to open your way; the second in line
with `B` (bump it up two rows), to fire the launcher. Forget the first and you hit your head on the ceiling: reset, no life lost.
```
 1 ##############################
 5 #............................|
 6 #............................|
 7 #............................|
 8 ################XXX###########
 9 #............................#
10 ##...........................#
11 #B...........................#
12 ##...........................#
13 #.........^.........A...<....#
14 #......==========............#
15 #.R..........................#
16 #################L############
```

## Level 2: "El Safari del Gummy" / "The Gummy's Safari" (`safari_gummy`)

`A` releases the Gummy, `B` `C` `E` the other Activators, `g` Gummy, `o` burrow, `M` spikes out, `m` spikes in, `+` blocks that become solid with `B`,
`%` grate, `D` door, `p` plate (stays pressed), `{` `}` arrow.

**Room 1, one switch, two spikes.** `B` hides the first spikes and brings out the second. Hit it before releasing, and again while the Gummy
walks between them (3.2 seconds).
```
 1 ########################
 6 #......................#
 7 #..g.....M.......m...o.#
 8 ########################
 9 #...A........B.........|
10 #......................|
11 #.R....................|
12 ########################
```
**Room 2, it goes where you cannot.** You share the floor. The Gummy goes through the grate and its plate opens the door above for you. It walks
between the two arrows for as long as you need: go over, turn the arrow with `B`, and it goes home.
```
 1 ##########################
 5 #...........#............#
 6 #...........D............#
 7 #...........D............#
 8 #........####===.........#
 9 #...A.......%......B.....|
10 #......==...%............|
11 #.R...g.....%.}.p....{.o.|
12 ##########################
```
**Room 3, the race.** The spikes at the end are hidden by `B`, at the other end of your corridor. Hitting `B` first closes the way back to `A`, so
release it first and then overtake it.
```
 1 ################################
 6 #..............................#
 7 #..g.....................M...o.#
 8 ################################
 9 #...A..........+........B......|
10 #..............+...............|
11 #.R............+...............|
12 ################################
```
**Room 4, taking turns.** You open for it, it opens for you, twice: hide the spikes, release it, its plate opens your door, turn the arrow, its second plate
opens the next door, and get to `E` before it reaches the last spikes.
```
 1 #######################################
 5 ...........#...........#..............#
 6 ...........D...........D..............#
 7 ...........D...........D..............#
 8 ........####===.....####===...........#
 9 ....A....B.%.......C...%.....E........|
10 ......==...%......==...%..............|
11 .R...g.M...%.}.p.....{.%p...........Mo|
12 #######################################
```

**Changed while building:** room 4 is 39 wide, not 38, with the last spikes at column 37 and the burrow at 38: with the Gummy at column 6 (its sign was on top of it) the race was
lost walking. 40 would not fit on the screen.

## The rest (builder's calls, the user can change them)

- No enemies, no stars; `modes: []`; temple stone, mud and lianas; the Jungle's music; `parTime` 200, `timeLimit` 1800; one important sign per room that shows
  the exit, the burrow, or in Ruins 3 and 4 the launcher, never the solution.
- **Looks of the new objects:** the launcher is a carved stone face that looks up, squashed when it fires; the grate is old bronze bars with leaves. New
  sprites and one new sound for the launch. The Ruins are lit: a temple wall with broken windows at dusk (the underground darkness hid the switches).
- **Prize:** `pieza_jungla_1` and `pieza_jungla_2`. The picture: the Crusher and the Gummy in front of a ruined arch.
- **Checks:** those of the Coast (each solution with real input, unprepared, at 20 FPS, `EXPECT=no` whole and by rooms, random attempts to skip each room),
  plus: every room already built with a Crusher and an Activator still behaves the same, by name the Abandoned Press room 4 and the Crusher Test
  room 2, where one can be lined up with the other.

## Measured with a throwaway copy (2026-12-25)

Real player input, at 60 and at 20 frames per second. All eight rooms are solved, and rooms 1 and 2 of the Ruins stay shut without preparing them.

| | Result |
|---|---|
| Ruins 3: time to get on the launcher | on it 0.55-0.68 s after the hit; it fires at 1.35-1.40 s |
| Ruins 4: the same | on it at about 0.97 s; it fires at 1.98-2.05 s |
| Height of the launch | 9.5-9.9 tiles in the game (10.5-10.8 in the copy), no damage, lands on the ledge |
| Safari 2 | the Gummy walked between the arrows for 15 s without a problem |
| Safari 3 | works walking or running, even starting 2 s late |
| Safari 4, as built | 0.8-0.9 s to spare walking, 1.2-1.3 s running |
| 3-2, falling in on purpose | 20 of 20 |
| 3-2, going forward without stopping, with or without a jump | 0 of 336 fall in |
| 3-2, stopping, jumping and turning at random near the crack | 7 of 520 land on the ledge, 6 of them end in the exit |
| 3-2, jumping from the ground below | 0 of 240 reach the ledge |
| Existing Crusher rooms with the new rule | their tests pass |

As built, the ledge: 0 of 684 jumps going forward touch the exit. Ruins 3 and 4: the Crusher as a step does not reach the way out from anywhere it can be put.

**For the user to judge:** the door under the path, whether the launch feels good, and whether the last two rooms of the Safari are a puzzle or a hurry.
