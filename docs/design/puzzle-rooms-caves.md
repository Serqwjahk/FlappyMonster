# Puzzle rooms, step 4, island 7: the Caves' two levels (2026-12-25)

**Status: APPROVED by the user on 2026-12-25 (approach A) and BUILT in 0.6.75, not played yet** (plan: [puzzle-rooms-plan-10](puzzle-rooms-plan-10.md)). Part of step 4 of [puzzle-rooms](puzzle-rooms.md); the ladder is in its § 8. The pair before it:
[the Frozen Coast](puzzle-rooms-frozen-coast.md). Rules of every object today: [puzzle rooms](../gameplay/puzzle-rooms.md).

## Why and what

The ladder gives the Caves the **Echo Bell**, five or six rooms per level. The bell already exists in the Echo Temple (7-4), where the echo hits Activators and weighs on scales. Here it meets the
Crusher and the Gummy. The Frozen Coast taught "call it, and decide where it stops"; the Caves teach **"be in two places at once"**.

- **Goals:** one new idea per room, the last room mixes them; a mistake costs a walk, another rehearsal or a reset, never a life.
- **From the user's lesson (the Press, room 7):** other ways of solving a room are impossible, or cost the reset, and the signs hint at the rule, never at the steps.
- **Not here:** two echoes at once and magnets (they wait for the Final), gravity (Starway), dark levels (a room has to be seen whole).
- **It fails if** a room can be solved without the bell, if it is not clear what goes back and what stays, or if a rehearsal has to be done against the clock.

## Approaches

| | Trade-off |
|---|---|
| **A. The rehearsal (RECOMMENDED)**: when the bell rings, the room goes back to how it was when you touched it, and the echo does for real what you rehearsed | the echo can do anything you can: hit, stand on plates, push, lift and pound Crushers. It needs a new "photo" of the room in the code |
| B. The bell of the Echo Temple as it is: nothing goes back; the echo only hits Activators and stands on plates | cheaper, but what you pushed stays pushed, so the bell becomes a free trip home, and about half of these rooms disappear |
| C. Two echoes at once | the most powerful, and too much to follow the first time. Kept for the Final |

## The new rule: the rehearsal

- You touch the bell (it hangs two tiles up: you jump under it) and it listens for 10 to 17 seconds, with the countdown it has today. Touching it again makes it ring early.
- **(my call)** When it rings, **the room goes back to how it was at the touch**: Crushers, plates, gates and the Gummy, also if it was already walking. You go back to the bell, and your echo repeats
  what you did, at the same moments, while you do something else.
- While it listens an Activator only takes note: the echo is the one who hits it. That is the user's rule of 0.5.325. Plates and gates work as always.
- **(my call)** The echo does to a Crusher what you did, **if there is one in that same tile at that moment**: lifts it, pounds it or pushes it. If it is not there, nothing happens.
- **(my call)** It repeats positions, as today: the step you used may be gone and it still climbs. It passes through everything and nobody can hurt it.
- **(my call)** A Crusher lifted from below **takes up whoever is standing on it**, if the head fits. You cannot lift yourself, but your echo can.
- One echo at a time: touching a bell sends the old one away. To touch it again you must first step away from it.
- Leaving the room or dying while it listens cancels it, and the room goes back.
- The Echo Temple does not change: the going back exists only inside puzzle rooms. Single player only, as the bell is today.

## Getting there: 7-1, Crystal Caverns

Earlier ways in: a tree house, a hut, a ledge under the path, a fake wall, an old cable car and a hollow iceberg. This one is **a flooded chamber under the tank**.

Everybody dives into that tank to hit the switch in its left corner. In the opposite corner, under the ledge where the Gust sits, some steps now go down. `o` exit, `a` the switch, `S` the Gust, `^`
spikes, `=` ledge, `X` the blocks the switch opens (the way on), `n` the new sign, `~` water.
```
     160
   89012345678901
26 #~~~~~~~~S~X.#
27 #~~~~~~~~==###
28 #a~~~^^~~~~###
29 ########~~~###
30 #######~~~####
31 ##~~~~~~~#####
32 ##o~~~~~######
33 ##on~~~#######
34 ##############
```
- The chamber is **seen from the tank**, below its floor, so the question is how to get in. It is on nobody's way: the tank's exit is higher up.
- Decoration: the top of a drowned belfry, with a big cracked bell. That is where the first level's name comes from.
- The sign is important, single player only, and goes last in the list of objects (saves remember lives by position). Text idea: "They say that at night it can still be heard ringing down there."
- Only solid rock becomes water. The switch, the spikes, the ledges and the Gust stay as they are, and so do the user's retouches in the geode.
- The second level opens by finishing the first.

## Level 1: "El Campanario Hundido" / "The Sunken Belfry" (`campanario_hundido`)

`R` `r` reset, `b` `d` bells, `A` `B` `E` Activators, `T` Crusher, `p` plate, `K` gate open only while its plate is pressed, `G` grate, `X` cracked wall, `|` exit, `=` drop-through platform.

**Room 1, in two places at once.** `B` launches the Crusher, but the gate `K` in its way is open only while somebody stands on `p`. Rehearse standing there; then launch it.
```
 1 ########################
 2 ########################
 3 #T..........K........E##
 4 ########################
 5 #......................#
 6 #......................#
 7 #......................#
 8 #......................#
 9 #...B..b...............|
10 #......................|
11 #R..................p..|
12 ########################
```
**Room 2, no way back.** `A` launches it and is at the bottom of a well nobody climbs out of. First pound the Crusher down to the row of the wall; then rehearse the fall. The bell takes you out.
```
 1 ########################
 2 #......................#
 3 #......................#
 4 #......................#
 5 #......................#
 6 #......................#
 7 #......................#
 8 #.........T............#
 9 #...b....===...........X
10 #......==..............X
11 #R.....................X
12 #############...########
13 #############...########
14 #############...########
15 #############...########
16 #############...########
17 #############A..########
18 #############...########
19 #############..r########
20 ########################
```
**Room 3, the lift.** The wall is too high. Rehearse lifting the Crusher from below, after waiting a little; then get on top of it before your echo arrives.
```
 1 ########################
 2 #########..............#
 3 #########..............#
 4 #########..............#
 5 #########..............#
 6 #########..............#
 7 #########...###........#
 8 #########...###........#
 9 #...........###........#
10 #...........###........#
11 #..b.....T..###........|
12 #...........###........|
13 #R...###....###........|
14 ########################
```
**Room 4, the step that isn't there any more.** The Crusher is the only step to the ledge of `A`, and also the only hammer for `E`, at the bottom of the pit. Push it over the pit and lift it one tile.
Rehearse climbing it and hitting `A`. Then pound it to the bottom: your echo climbs a step that no longer exists.
```
 1 ########################
 2 #......................#
 3 #......................#
 4 #..........A...........#
 5 #......................#
 6 #......................#
 7 #......................#
 8 #.........###..........#
 9 #..b...................|
10 #......................|
11 #R...T.................|
12 ########.......#########
13 ########.......E########
14 ########################
```
**Room 5, the door it remembers.** `A` is behind the gate, and only the Crusher on the plate (under the grate) keeps it open. Rehearse going in; then take the Crusher off the plate and lift it one
tile, over the bump. The gate has shut, but your echo is already inside.
```
 1 ##########################
 2 ##########################
 3 #.A...Kb.................#
 4 #.....K..................#
 5 #r....K..................#
 6 ##########...............#
 7 #........................#
 8 #...........==...........#
 9 #........................X
10 #..........==.G..........X
11 #R.....T......p....#.....X
12 ###############...########
13 ###############...########
14 ##########################
```
**Room 6, everything.** Bell `b`: your echo lifts you to the ledge. Bell `d`: rehearse the well. Then ride the Crusher back down to the row of the wall before your echo hits `A`.
```
 1 ########################
 2 #..........#############
 3 #..........#############
 4 #....d.....#############
 5 #..........#############
 6 #..#.......#############
 7 #..#####...#############
 8 #..#####...#############
 9 #r.#####...............#
10 ##A#####...............#
11 ########..T....b.......X
12 #......................X
13 #R..........#..........X
14 ########################
```

## Level 2: "El Gummy Espeleólogo" / "The Caving Gummy" (`gummy_espeleologo`)

`g` Gummy, `o` burrow (it opens your exit), `B` releases it, `N` `Y` spikes out until you change them, `Q` `W` spikes that come out when you do, `p` `q` plates, `{` arrow. The Gummy also goes back when the
bell rings, so you can release it, touch the bell and rehearse **watching it walk**: your echo will be in step with it.

**Room 1, four feet.** Two plates, one for each spike, at the two ends of the room. Your echo stands on `p` and you on `q`.
```
 1 ##########################
 2 #........................#
 3 #........................#
 4 #........................#
 5 #.g.........N..Y......o..#
 6 ##########################
 7 #........................#
 8 #........................#
 9 #........................#
10 #........................#
11 #.......b..B.............|
12 #........................|
13 #R..p.................q..|
14 ##########################
```
**Room 2, four hands.** `A` hides `N` but brings out `Q`: it must be hit when the Gummy is between them. The same with `C`, `W` and `Y`. `A` is in a well with no way out, so that one is for your echo.
```
 1 ############################
 2 #..........................#
 3 #.g.....Q...W...N...Y....o.#
 4 ############################
 5 #.................#........#
 6 #...B..b..........#........|
 7 #.................#........|
 8 #R................#........|
 9 #########...##....#....#####
10 #########...##....#...=#####
11 #########...##....#.C..#####
12 #########...##.......==#####
13 #########r..##.........#####
14 ##########A#################
15 ############################
```
**Room 3, the bridge is the ladder.** The Crusher already fills the hole in the Gummy's floor, but `B` is up on the ledge, and the only way up is that Crusher, lifted two tiles from below.
Rehearse the climb with it up; then pound it back into the hole before your echo hits `B`.
```
 1 ########################
 2 #....................###
 3 #....................###
 4 #..................B.###
 5 #....................###
 6 #....................###
 7 #...........############
 8 #.....b..............###
 9 #....................###
10 #.......g..........o.###
11 #....######T##########.|
12 #......................|
13 #R.#...................|
14 ########################
```
**Room 4, hold first, hit later.** The two Crushers are floor upstairs, and the floor missing downstairs. Each one drops when the Gummy has walked over it. Your echo stands on `p` until you are through the
gate, and then falls into the well and pounds `A`. You wait on the other side for `C`.
```
 1 ##########################
 2 #........................#
 3 #.g......................#
 4 ######T#######U####..#####
 5 #........................#
 6 #.o...................{..#
 7 ######.#######.###########
 8 #.....#.......#.K........#
 9 #....b..B.......K...C....|
10 #...............K........|
11 #R.......p......K........|
12 ##########...#############
13 ##########...#############
14 ##########...#############
15 ##########...#############
16 ##########r..#############
17 ###########A##############
18 ##########################
```
**Room 5, everything.** The Crusher is your lift and also the Gummy's bridge. In one rehearsal: lift it, release the Gummy and stand on `p`. Then ride it up and hit `C`, on the ledge, when the Gummy is
between `W` and `Y`.
```
 1 ##############################
 2 #............................#
 3 #............C...............#
 4 #............................#
 5 #............................#
 6 #######.################..####
 7 #.g.......W..N...Y...o.#..####
 8 #######.################..####
 9 #....................#.......#
10 #....................#.......#
11 #..b...T..B..........#.......|
12 #....................#.......|
13 #R...#.=.......p.....#.......|
14 ##############################
```

## The rest (builder's calls, the user can change them)

- No enemies, no stars; `modes: []`; the Caves' music (`cuevas_1`, `cuevas_2`); `parTime` 300 and 330, `timeLimit` 1800; one important sign per room that shows the exit or the burrow, never the
  solution. The one of room 1 says the rule: "What you do while the bell listens is only a rehearsal. When it rings, your echo does it for real."
- **Looks:** the drowned belfry: cave rock, beams, ropes and broken bells at the back. When it rings, the screen flash the bell has today; during the rehearsal, a thin blue frame around the room, so that it
  is always clear that nothing counts yet. The bell keeps its art and its sounds.
- **Prize:** `pieza_cuevas_1` and `pieza_cuevas_2`. The picture: a Crusher as the clapper of a big bell, the Gummy with a miner's helmet covering its ears, and its see-through echo beside it.
- **Checks:** those of the Frozen Coast (real input, after a reset, at 20 FPS, the rooms in a row, late double jumps), random play in every room, the Echo Temple as it is today, and every room already
  built still behaves the same.

## Measured with a throwaway copy (2026-12-25)

A prototype of the rehearsal in the real game, played with real player input, and a search program that tries every order of moves of you and of your echo, with the player's real body and the real
double jump (2 % faster). It has no clock: it lets the echo wait as long as it likes. Preview, undecorated: `~/FlappyMonster_pruebas/puzles_cuevas/vista_previa.png`.

| | Result |
|---|---|
| The eleven rooms, played to the end | 11 of 11 at 60, 20 and 144 FPS |
| The rooms of each level in a row, each one after a messy try and its reset | 11 of 11 at 60, 20 and 144 FPS |
| Belfry 1 to 6 without the bell, every order of moves | no way out in any |
| Belfry 1, 3, 4, 5 and 6 with the bell, every order of moves | only the idea of the room, with variations (in 4 and 6 you and your echo can swap some jobs) |
| Belfry 2 with the bell | the search did not finish. Its only Activator is at the bottom of the well, so an echo has to hit it |
| Caving 3 and 5 without the bell, every order of moves | with the bridge down `B` cannot be reached; the ledge of `C` cannot be reached at all |
| Caving 3, running from `B` down to the bridge as fast as possible | the Gummy falls first |
| Caving 1 | running from one plate to the other takes about 4.3 s; the Gummy goes from one spike to the next in 1.4 s |
| Random play, 45 to 60 games of about a minute in each room | no room was ever passed, with or without the echo; nobody stuck in a wall; every reset right |
| Seconds of rehearsal my player used, out of those the bell gives | from 1.8 of 12 (Caving 1) to 10 of 14 (Belfry 4), waits included |
| The way in, from anywhere in the tank | 15 of 15, in 60, 20 and 144 FPS |
| Coming back up without taking the exit | 14 of 15 within four tries; it is a fiddly swim |
| Today's puzzle rooms and the Echo Temple's rules, with the prototype in the code | their 933 and 21 checks pass |

**What the measuring changed**
- **Five rooms asked for a perfect double jump** (11 px to spare at 60 FPS, impossible at 20). They were drawn again: what you must do has a whole row to spare.
- Belfry 4 could be passed without the bell with a perfect jump to the ledge. The ledge is now one row higher, and the Crusher has to be lifted first.
- Belfry 5 could be left entirely to the echo, because plates only took note during the rehearsal. Now they work as always, which is also one rule less to explain.
- The bells were on the floor, and then on a ledge: the first rang by accident and the second was a step. So they hang.

**Not checked in the throwaway copy** (all done while building it): leaving the room or dying while the bell listens, several Crushers moving at the instant of the ring, `level_solve` and the race bots of 7-1 with the chamber
(also a new place to hide in hide-and-seek), and the sign of Caving 1, which now covers the plate.

**Changed while building (0.6.75):**
- Whoever is standing on the Crusher when it is launched is not hurt: in Belfry 6, solved the right way, your own echo launches it under you.
- The echo has a light-blue silhouette behind it. Almost black and see-through, against the cave only its face could be seen. Only in the rooms: the Echo Temple is as it was.
- The bells hang from a wooden yoke and two ropes, up to the ceiling. The Echo Temple's keep their stone arch.
- **Three more reset buttons**, found missing by the independent review: Caving 2 (second well, column 16 of row 13), Caving 4 (right of `K`, column 19) and Caving 5 (right-hand chamber, column 23). From those places
  there was no way back and no button in reach.
- A Crusher that flies through the row above yours only brushes your antennae: in Belfry 5, waiting by the exit cost a heart.
- The sign of Caving 1 no longer covers the plate. 7-1 has no bots and is not offered for hide-and-seek, so there was nothing to check there.

**For the user to judge:** whether it is clear that a rehearsal does not count, whether "your echo does not wait for you, unless you rehearsed waiting" is learnt by playing, whether Belfry 5 and Caving 4
and 5 are a good challenge or too much, and whether the steps under the Gust are too hidden.
