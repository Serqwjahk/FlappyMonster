# The magnets, reworked: a real magnet (2026-12-25)

**Status: APPROVED by the user on 2026-12-25** (rule, rooms and erasing the best times) **and BUILT in 0.6.76** ([plan](magnets-rework-plan.md)). It replaces the rules of
[the Frozen Coast's design](puzzle-rooms-frozen-coast.md) and five of its ten rooms. How they work, room by room, with the history: [puzzle rooms](../gameplay/puzzle-rooms.md).

## Why

The beta testers, through the user: the magnets "make no sense". Crushers keep moving with the magnet off, stop out of nowhere with it on, and sometimes stop when they hit you.
Measured in the game (0.6.75):

| Complaint | Cause |
|---|---|
| Moves with the magnet off | "once it sets off it arrives": up to 16.4 tiles, 3.3 s, after switching it off |
| Stops out of nowhere | anyone in the next tile stops it, even the 11 px of antennae of a player one row below, for as long as they stand there |
| Stops when it hits you | "you are the stop": it stops from 2 to 42 px before touching you, depending on the moment |

- **Goals:** what you see is what happens, every time; the rework makes the rooms richer, with sense.
- **It fails if** a room asks for reflexes, if a Crusher ever does something its magnets do not explain, or if a sensible first try costs a heart.
- **Not here:** new objects, magnets online.

## Approaches

| | Trade-off |
|---|---|
| **A. A real magnet (CHOSEN by the user)** | on pulls, off lets go. It can be parked anywhere, like a crane, so half of the rooms are redrawn |
| B. An express trip: once called it goes to the end, and the switch locks | fewest rooms to change, but the switch does not answer |
| C. Keep "you are the stop", fix the rest | the smallest change, but testers would still see it stop on contact |

## The rule

**On, it pulls all the iron on its line. Off, it lets go.**

- **On:** the Crusher leaves at once and goes until it touches the magnet or something solid. No warning shiver: nothing it does on the way can hurt.
- **Off:** it stops on the tile it is entering, and is yours again.
- **It starts gently** (40 to 320 px/s in 1.1 s). The first tile takes 0.55 s, and switching on and off takes a player 0.3 to 0.4 s, so **a quick on and off moves it exactly one tile**. Precision never
  depends on reflexes.
- **The closest magnet wins, always.** Not the first one that had it: what is on the screen decides. One it passes in front of can catch it.
- **You in its way:** it pushes you along and never hurts. If you are squeezed against something it waits, pressing, and goes on by itself when you leave; switched off meanwhile, it backs to the tile it
  came from. Your antennae do not count: it passes over them.
- **Same as today:** it carries whoever is on top; a held Crusher does not move for you; a launch is stronger than the magnet; two in a row go together; never leaves its room.
- **(my call)** A Crusher that is moving cannot be launched. Today that is silent; now it thuds.

## The rooms

`R` reset, `A` `B` `C` `E` Activators, `T` `U` Crushers, `G` grate, `X` cracked wall, `D` exit, `=` drop-through platform, `g` Gummy, `o` burrow, `M` spikes, `p` plate. In these drawings the magnets are numbers.

**Unchanged:** Shipyard 2 (the ferry), Stowaway 1, 3 and 4. Their solutions work as they are.

### Shipyard 1, it comes to you (retouched)
Same idea. The Crusher could now be parked where launching it hits whoever just hit `B`, so `A` and `B` move to the left of the magnet: behind it, always safe. `1` looks right, off.
The step at (8,11) (added after the review) keeps it from being pushed along the floor to the left of `B`.
```
 1 ########################
 2 #...........############
 3 #...........############
 4 #...........############
 5 #...........############
 6 #...........############
 7 #......1...........T####
 8 #...........############
 9 #..A.B.=...............X
10 #.==...................X
11 #......#...............X
12 ########################
```
### Shipyard 3, the crane (new)
`A` pulls left, `C` pulls right, both off. `B` drops the Crusher. Park it exactly over `E`, which opens the exit. Too far? The other magnet brings it back. Dropped in the wrong place, it costs the reset.
It teaches the crane, and with both magnets on, that the closest one wins.
```
 1 ########################
 2 ########################
 3 ##1.T................2##
 4 ##....................##
 5 ##....................##
 6 ##....................##
 7 ##############E#########
 8 ########################
 9 #...A.......C......B...D
10 #......................D
11 #......................D
12 ########################
```
### Shipyard 4, two at once (new; the merry-go-round goes)
Both are pulled by the same magnets and `B` drops both at the same time. The exit asks for the two `E`. They hang 8 tiles apart and the buttons are 5 apart, so the **distance** has to change first:
send them to one side; the first one stops against the magnet and the other keeps coming. Let go at the right distance, then carry the pair. With both magnets on, they drift apart again: no mistake is final
until `B`.
```
 1 ########################
 2 ########################
 3 ##1..T.......U.......2##
 4 ##....................##
 5 ##....................##
 6 ##....................##
 7 ############E####E######
 8 ########################
 9 #...A.......C......B...D
10 #......................D
11 #......................D
12 ########################
```
### Shipyard 5, everything (one more trap)
As before: `C` lowers it, `A` calls it, park it by the post, ride it down, ferry across, `E`, launch. Two changes: you no longer stop it with your body, you let go of it (any of four tiles will do); and
`A` also drives a new magnet at the bottom of the pit, awake while the other sleeps. Ride the ferry like that and it catches you half way: the closest one wins. You have to lower the Crusher **one** tile,
where nobody pulls it, hit `A` again, and only then lower it to the ferry's row. `1` right, off; `3` left, on; `4` up, off; `5` up, on.
After the review, `B` moved from the exit floor to the bank, next to `E`: from there no launch can ever hit whoever fires it. And two small ledges lead from the exit floor back up: whoever
got off the ferry on that side without touching `E` was shut in there, with the reset across the pit.
```
 1 ###################################
 2 #..........######..............T..#
 3 #.....A....######.................#
 4 #..........######....B..E.........#
 5 1.................................#
 6 #.....#........................4..#
 7 #.....#.....................3.....#
 8 #.=========..........######.......#
 9 #....................######..==...X
10 #...C....===.........#######...==.X
11 #....................######.......X
12 ############.........##############
13 ############.........##############
14 ############=........##############
15 ############.........##############
16 ################5##################
```
### Stowaway 2, two holes and a stop (new)
`A` is a lever: everything left or everything right, so nothing can be parked. `C` switches off three at once: the ones under the holes (`1`, `2`) and `5`, a stop above the track. The first hit drops `U` into
the near hole. `T` stays under the stop, just short of the far hole: let it pass, wake the magnets, and bring it back over the hole. Solution: A A C C A. Falling on top of the other one costs the reset.
```
 1 ########################
 2 ################5#######
 3 #...3..........UT...4..#
 4 #......................#
 5 #.g..................o.#
 6 ########.#########.#####
 7 #.......1.........2....#
 8 #......................#
 9 #......................#
10 #......................#
11 #...A......C.......B...D
12 #......................D
13 #......................D
14 ########################
```
### Stowaway 5, everything (new)
`A` does two jobs: it lowers the trapdoor `T` to the hole downstairs (`1`) and wakes `3`, a stop right over the plate. `C` is a lever that sends `U` left or right along its tunnel: without the stop it runs past
the plate. So `B`, wait until the Gummy has crossed the trapdoor, `A`, and `C`. Too early and the Gummy falls in; `C` without `A` and the spikes stay out, but it can come back.
```
 1 ##################################
 2 #................................#
 3 #.g..............................#
 4 #########T#############..#########
 5 #................................#
 6 #................................#
 7 #.o.............M............{...#
 8 #########.########################
 9 #........1###########3############
10 #................2...p.........U4#
11 #....B.A...C....#################D
12 #................................D
13 #................................D
14 ##################################
```

## Measured with a throwaway copy (2026-12-25)

The rule and the ten rooms in the real game, played with real player input. Preview: `~/FlappyMonster_pruebas/imanes/vista_previa.png` (test drawing: no sky or decorations).

| | Result |
|---|---|
| After switching off | stops within 1 tile, 0.3 s at most |
| Jumping in front, or standing one row below | never stops it |
| A player doing random things around four Crushers, 90 s at 60, 20 and 144 FPS | no heart lost, never inside one |
| The ten rooms, solved | 10 of 10 at 60, 20 and 144 FPS; also in a row, each after touching everything and its reset |
| Launching in Shipyard 1 and 5 from every place it can be parked | never hurts |
| Switches at random, 20 hits, 115 games per room | Shipyard 3: opens in 1; Shipyard 4: none; Stowaway 2 and 5: 5 each |
| Shipyard 4 with only one in its place; Stowaway 5 with everything prepared before `B` | does not open |
| Shipyard 5 without thinking of the pit magnet | the ferry sinks with you on it; no harm, reset |
| Stowaway 5, when `A` works | from 4 to 14 s after `B` |

**What the measuring changed.** With the new rule and the old drawings, the merry-go-round opened in 3 hits and Stowaway 2 in 2: that is why they go. The layout of Stowaway 2 comes from a search program
over millions of layouts: no quick hit in the middle of a trip solves it in fewer steps than thinking does, and hitting the two levers in turns never does.

## The rest (builder's calls, the user can change them)

- Same level ids, exits, prizes and signs that show the goal and never the steps. The sign of Shipyard 1 says the new rule: on, it pulls; off, it lets go. The texts of the redrawn rooms are checked one by one.
- The best times of the two levels are erased, as with the Fortress: the rooms are other ones.
- New look for "pressing" (it strains against you) and one new sound for it. Nothing else new to draw.
- Built rooms without magnets do not change. Neither does the protocol.
- **Checks:** those of the Frozen Coast's rooms, plus the complaints themselves as tests, so they cannot come back.

**For the user to judge:** whether the crane feels good (the gentle start, the speed), whether Shipyard 4 is a good challenge or fiddly, and whether the pit magnet of Shipyard 5 is noticed in time.
