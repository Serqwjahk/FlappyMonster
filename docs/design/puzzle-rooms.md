# Puzzle rooms: the Crusher, the waiting Gummy and the room reset (2026-12-24)

**Status: approved by the user (2026-12-24). Step 1 is BUILT (0.6.61: [what it does today](../gameplay/puzzle-rooms.md),
[its plan](puzzle-rooms-plan.md)) and so are step 2 (0.6.62: [its plan](puzzle-rooms-plan-2.md)) and step 3 (0.6.63: [its
plan](puzzle-rooms-plan-3.md)), played by the user (2026-12-25: "the levels are quite good"). Step 4, the other islands: its ladder is
approved (§ 8); the first island, the Meadow, is [built, 0.6.67](puzzle-rooms-meadow.md); the second, the Coast, [built, 0.6.69](puzzle-rooms-coast.md), the third, the Jungle,
[built, 0.6.70](puzzle-rooms-jungle.md), the three played by the user ("all good"); the fourth, the longer Fortress, is [built, 0.6.71-0.6.72](puzzle-rooms-fortress.md), also played ("all good"); the fifth, the Mountains, is [built, 0.6.73](puzzle-rooms-mountains.md); the sixth, the Frozen Coast, is [built, 0.6.74](puzzle-rooms-frozen-coast.md), also played ("all good"); the seventh, the Caves, is [built, 0.6.75](puzzle-rooms-caves.md); the eighth, the Starway, is [built, 0.6.77](puzzle-rooms-starway.md).** Chosen by the user: restoring ONLY the room
(approach A, § 3) and a Gummy that WAITS until a button releases it. What the user said is marked "the user"; what is
marked **(my call)** is a proposal they can change.

## 1. What and why

The user wants a new kind of level: puzzles made with objects that are pushed, launched and prepared, instead of
jumping and fighting. Two central ideas, both theirs:

- **The Crusher** ("aplastador"): a cube with a happy face, without physics, that you push in every direction. Put it in
  the right place, set it off, and it charges and breaks the cracked wall you cannot break.
- **The Gummy that needs a path**: it always walks forward and explodes if it hits a wall. You go below, it goes above.
  You make its path, and the plates it steps on open yours. That is why saving it matters.

Both can be ruined by the player, so there are **rooms** and a **reset button** that restores only its own room.

**Goals**
- A mistake costs time, never the level: no puzzle can be left without a way out.
- The player understands what an object will do BEFORE setting it off.
- 2 secret puzzle levels per island in the end, mixing new objects with old ones (dispensers, belts, doors, ON/OFF).

**Not in this design**
- Online: puzzle levels are single player (`modes: []`) **(my call)**.
- Changes to existing levels.
- A generator for puzzles: every room is thought out by hand.

**It fails if**
- the perfect position depends on pixels or luck;
- repeating a room means repeating the whole level;
- a room can be skipped without its puzzle (lesson of `arrecife_globo`: the mechanic that is the point of a level gets
  no way around it, [progression-ideas](progression-ideas.md) § 12).

## 2. What already exists

| Exists | Use here |
|---|---|
| `crackwall` with `breakBy = ram`; `Entity:ramInto` | the wall the Crusher breaks. Today only horizontal ramming and walls 1 tile wide |
| ON/OFF Activators and `links` (`Level:signal`) | what sets off the Crusher and releases the Gummy. No lever is needed |
| Drop-through platforms | the player climbs through them to hit the Crusher from below |
| `Entity:resetToHome`, `Level:setTileRaw` | the pieces of a room reset |
| Door, conveyor, Freezer (`activatable`), trampolines, dispenser | the Gummy's obstacles and the player's gates |
| UP prompt of the important signs ([showcase](../gameplay/showcase.md)) | the reset button's prompt |
| `Collect.onFinish` | a collectible for finishing a level without a boss, data only |

Missing: rooms, pressure plates, a block that pops an object out without breaking, spikes that can be switched off.

## 3. Approaches for the reset

| | How | Trade-off |
|---|---|---|
| **A. Restore only that room (CHOSEN by the user)** | rooms are rectangles; the reset puts their tiles and objects back | the most new code, but shared by every puzzle object; other rooms stay solved |
| B. Restart the level from that room | reuse the pause's RETRY with a room number | less code, but the earlier rooms go back to unsolved unless each one's state is saved |
| C. Each object resets itself | link the button to every object | no rooms, but one forgotten link leaves a broken puzzle |

## 4. Rooms and reset

**Data:** level key `rooms: [{ id, col, row, w, h, entry: [col, row] }]`. New shared system `Rooms` (next to `BossZones`).
In the editor a room is drawn like a boss zone, with its entry point. Rooms cannot overlap (editor warning).

**The button:** object `roomreset`, placed inside its room (or `room = id`). It works by standing next to it and
pressing UP, with the same prompt as important signs, so nobody resets by accident with a jump **(my call)**.

**Also in the pause menu:** RESET ROOM, only while inside a room **(my call)**. Without it, a badly placed Crusher could
block the way to the button. It is free, unlike RETRY.

**What happens** (about 1 s in all): control is taken, a transition covers the screen, the room is restored, the player
appears at `entry`, the transition opens. The transition is an image-based wipe with its own sound.

**What is restored**
- Every tile of the rectangle: broken blocks, Activators, ON/OFF Blocks, thin ice.
- Every object PLACED in the room, also those that were pushed or carried out of it, died or were used up.
- What dispensers and pop blocks had released goes back to their reserve; projectiles in the room disappear.
- A room object in the player's hands goes back to its place.

**What is not**
- Stars, lives, shards and other pickups already taken: they stay taken, and count once.
- Enemies already defeated come back, but do not give points or count as kills again.
- Time, lives and the other rooms.

**Dying** in a room: a life as always, back to the room's `entry`, and the room STAYS as it was **(my call)**. Entering a
room makes its entry the respawn point; checkpoints are not needed inside.

**Details the code forces**
- `Sim.stepEntities` removes dead objects from the list in single player, so `Rooms` keeps its own list of the room's
  objects from the start of the level and puts them back.
- Objects hidden in blocks are buried once (`Sim.buryPlaced`): the reset buries them again.
- Rooms wake whole when the player enters: today far objects sleep, and a Gummy could stop at the edge of the screen.
- Nothing in the room may be linked to an Activator of another room (editor warning).

## 5. The Crusher (`crusher`)

One tile, solid, happy face. It floats: no gravity, no wind, no belts.

| The player | The Crusher |
|---|---|
| hits it from below with the head | goes up 1 tile |
| ground-pounds it | goes down 1 tile, with the player on top |
| walks against its side for 0.2 s, feet on something | goes 1 tile that way |

- **Always exact tiles (my call):** each push is one tile, with a short slide (0.15 s). That way "the perfect position" is
  counted, not guessed.
- It goes THROUGH platforms you can cross, and stops at anything solid: blocks, doors, boxes, other Crushers and the
  room's edge. If it cannot move, it shakes and makes a dull sound.
- **Setting it off:** a linked Activator, on every change (like the Freezer). Ground pound stays free to push it down,
  which was the user's own doubt.
- **Direction** (`dir`: up, down, left, right) is fixed for each Crusher, and it always LOOKS that way with an arrow on
  its body, so the player can plan.
- **Launch:** its face turns furious and it shakes for 0.4 s, then charges. It breaks every cracked wall and breakable brick
  in its way and goes on until something solid or the room's edge stops it. Then it is happy again and can be pushed and
  launched as many times as needed. `bomb_rock` still needs a bomb.
- **It hurts while charging:** 1 hit to a player in its way, and it passes through without squashing them. Enemies
  are thrown out **(my call)**.
- The cracked wall needs two additions: being broken from above and below, and a width (`cols`) for floors and ceilings.

Example: the Crusher faces right, but it is low and the wall is high. The platforms (`=`) let you get under it.

```
 ##############################
 #                       X    #     X  cracked wall
 #        . . . . . . . >X    #     .  the row it must reach
 #      =====            X    #     =  platforms you can cross
 #                       ######
 #      =====                 #
 #       [C>]        A        #     C> Crusher, launches right
 # R                          #     A  Activator     R  reset
 ##############################
```

**Two or more Crushers** (the user): one gets in the other's way and must be moved or launched first. This needs no extra
code, since they are solid to each other.

## 6. The Gummy that waits (`trailgummy`)

A new type: the normal Gummy pauses and turns round at walls.

- **It waits** in its burrow at the start of the room and looks impatient. Its linked Activator RELEASES it (the user).
  Hits on the Activator while it walks do nothing to it.
- **It walks nonstop** at a constant pace, slower than the player. It does not turn at edges: it falls and goes on walking.
- **It explodes** on hitting a wall, a closed door, a box or a Crusher from the side, and on touching spikes, lava or
  an enemy. The explosion is only for show: it hurts nobody and breaks nothing.
- **After exploding, only the Gummy goes back** to its burrow and waits **(my call, told to the user in chat)**. What you
  prepared stays, so you correct the mistake and release it again. The reset button restores everything.
- Player and Gummy do not hurt each other, and it cannot be stomped.
- Trampolines throw it forward. The rule that a trampoline ignores the same object for 4 s is cleared when it goes back.
- **Its goal is another burrow.** When it arrives, the room is SOLVED: the burrow opens the way linked to it, and the Gummy
  comes out of the burrow of the next room. In the data it is one Gummy per room, so resetting one never touches another
  **(my call)**.
- **The room's exit is always opened by the final burrow**, never by a plate halfway. Plates open pieces of the path inside
  the room. Otherwise it would be enough to let the Gummy explode after the plate.

**Preparing and reacting:** blocks and Activators work while it walks. The first rooms are solved only by preparing;
later ones can ask for one hit at the right moment.

**Seeing both paths:** the screen is 11 tiles high, so the two paths fit in 11 rows. The first rooms also fit in 20
columns, so everything can be planned without moving the camera.

```
 ########################################
 #(o)g>  v      ___         v        (o)#    (o) burrows   v plate
 ###############   ####################-#
 #              [T]                    |#    [T] pop block with a trampoline
 #                                     |#     |  the exit door, opened by the final burrow
 # R  A                                |      A  releases the Gummy
 ########################################
```

## 7. The objects that go with them

| Object | Rule |
|---|---|
| **Pressure plate** (`plate`) | Pressed by the Gummy, the player, boxes, enemies or a Crusher resting on it. `hold` = only while something is on it; `latch` = stays pressed until the reset. It can drive everything an Activator can |
| **Pop block** (`popblock`) | Hit with the head from below, it pushes its object out on top and does NOT break. Contents: trampoline, box, small box, bomb. With a trampoline, another hit puts it back in **(my call)**, so a mistake does not need a reset |
| **Arrow** (`turnarrow`) | On the floor: the Gummy that steps on it goes the way it points, without exploding. A linked Activator flips it |
| **Retractable spikes** (`popspikes`) | In or out depending on what is linked. For "removing spikes" from the user's text |

**Links:** today `Level:signal` only understands ON/OFF tiles. It must also accept a plate or a burrow as the source, and
so must the links of ON/OFF Blocks. The editor deletes links whose source is not an Activator: it has to accept these too.

**Extra objects, all four wanted by the user (2026-12-25); each is built with its island (§ 8):**
- **Corner block:** pushed tile by tile like a Crusher (the user: place them so that a launched Crusher turns at every corner and reaches its
  goal, "after having built the path"). It turns a launched Crusher 90°. **(my call)** its back is a wall, and a closed loop stops the
  Crusher instead of running for ever.
- **Twin Crushers:** pushing one makes the other do the mirrored move (the user: to reach things that are normally impossible). **(my call)** if
  one is blocked the other still moves, so the distance between them is part of the puzzle.
- **Grate:** lets objects through but not the player, or the reverse.
- **Magnet:** pulls a Crusher off a wall.

**Idea of the user, 2026-12-25 (designed in [the Jungle's pair](puzzle-rooms-jungle.md)): the Crusher also PRESSES Activators, and a launcher block.** In their words:
a room where you must get very high and one jump is not enough; there is a launcher box ("like a trampoline, but a block, and considerably
stronger") that only fires with an Activator, which is far away, and you cannot be in two places at once. A Crusher
squashes that Activator while you stand on the box.
- **Crusher on an Activator:** a CHARGING Crusher that ends against an Activator hits it, like a head bump. To decide: also when pushed or
  pounded onto it? To check: that no room already built changes, and that a Crusher hitting its OWN Activator does not launch itself for ever.
- **Launcher block:** solid, fires whoever stands on it when its signal changes. The wait until the Crusher arrives is the time to climb on
  it, so the distance is the difficulty.
- **(my call)** where: the Jungle (island 3), whose theme is already two Crushers and doing two things at once; to be confirmed when its turn comes.

## 8. The secret levels

- The story has 9 worlds: 2 per island = 18 levels. They are optional, like the other secret levels.
- **Finding them (my call):** the first through a secret exit in a normal level of the island, and the second opens by
  finishing the first. Two hidden exits per island would be too many: 5 worlds already have one or more secret levels, and a
  level can only lead to one secret (`Worlds.secretExitOf`).
- **Shape:** 3 to 5 rooms. The first teaches the idea without danger, the next ones combine it, and the last asks for
  everything. One level of each pair is centred on the Crusher and the other on the Gummy.
- **First island: the Fortress (my call)**, because belts, dispensers and Freezers belong there.
- **The ladder (approved by the user, 2026-12-25): difficulty climbs and every island brings something new.** In story order, one island at a time:

| Island | New for the player | Rooms per level |
|---|---|---|
| 1 Meadow | Crusher, Activator, cracked wall · Gummy, pop block | 3 |
| 2 Coast | plates and boxes as weights · arrows | 4 |
| 3 Jungle | two Crushers in one room, **grate** · retractable spikes | 4 |
| 4 Fortress | **corner block**, belts: new rooms added to today's five | 6-7 |
| 5 Mountains | **twin Crushers** | 5 |
| 6 Frozen Coast | **magnet** | 5 |
| 7 Caves | Echo Bell | 5-6 |
| 8 Starway | gravity zones, beep blocks | 6 |
| 9 Final | everything mixed | 6-7 |

- The two Fortress levels STAY on island 4 and were made longer on its turn (0.6.71: rooms 6 and 7); the Line is edited by hand by the user: only add rooms.
- **What they give (the user, 2026-12-24):** a puzzle piece each (§ 11).
- The menu's demo bot must not pick them: it cannot solve them.

## 9. Order of work

| Step | What | What the user gets |
|---|---|---|
| 1 — **built, 0.6.61** | Rooms, reset, Crusher, cracked wall in 4 directions | a test level with 3 Crusher rooms |
| 2 — **built, 0.6.62** | Waiting Gummy, burrows, plate, pop block, arrow, spikes | a test level with 3 Gummy rooms |
| 3 — **built, 0.6.63** | The two Fortress levels, on the map, with secret exit and prize | playable in the story |
| 4 — **Meadow built, 0.6.67; Coast, 0.6.69; Jungle, 0.6.70; longer Fortress, 0.6.71; Mountains, 0.6.73; Frozen Coast, 0.6.74; Caves, 0.6.75; Starway, 0.6.77** | The other 8 islands in order (the ladder of § 8), each with its new object; the Fortress pair extended on its turn | the rest |

Each step ends with the user playing it. Step 3 was approved on 2026-12-25.

## 10. For whoever builds it

- Simulation without graphics, sound or input, like everything shared (golden rule 1), although no online mode uses it.
  New object types mean `Protocol.VERSION` + 1. The reset itself is only connected in single player.
- Art as files, 16 px per tile at ×4, few colours and original shapes. Crusher: happy, pushed, furious, charging and
  stuck. Every new object with its island variants only when its first level needs them.
- Texts (pause, prompt, signs) in `assets/lang/translations.csv`, in every language.
- Pages to write or update: a new gameplay page for puzzle rooms, the level format, the editor, traps and
  mechanisms, menus (pause), and the generated reference tables.

**Tests** (new harness `puzzle_rules` in `tools/tests/run.sh`, with its README row)
- Crusher: one tile per push in each direction, crossing platforms, blocked, launched in 4 directions, two in a row.
- Reset: after breaking, moving, carrying out, killing and using up everything, the room equals its start; the room next
  door does not change; pickups are not given twice.
- Gummy: release, each way of exploding, return with the preparation intact, trampoline, arrow, burrow to burrow.
- **Each room of each level has its written solution** (the list of pushes and hits), and the test runs it to the end.
  `level_solve` cannot do it: it does not move objects.

What only the user can judge: whether the puzzles are fun and clear, the 0.2 s push, the Gummy's pace, the looks and the sound.

## 11. The prize for the puzzle levels

**Approved by the user (2026-12-24) and built in 0.6.63:** a puzzle piece per level, with the two pieces of an island forming a picture
in the Collection. It uses the existing catalog (`collectibles.json`, `Collect.onFinish`) and needs new images only.
