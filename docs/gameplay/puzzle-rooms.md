# Puzzle rooms: the Crusher, the trail Gummy and the room reset

Levels made of ROOMS that are solved by placing objects and setting them off. Each room can be put back as it was at the
start without touching the others. Single player only. Design, with what is still to come (the other islands):
[puzzle-rooms](../design/puzzle-rooms.md). This page describes what is built (step 1, 0.6.61; step 2, 0.6.62; step 3, the two
levels of the Fortress, 0.6.63; step 4, island by island: the Meadow, 0.6.67; the Coast, 0.6.69; the Jungle, 0.6.70; the longer Fortress, 0.6.71; the Mountains, 0.6.73; the Frozen Coast, 0.6.74; the Caves, 0.6.75; the Starway, 0.6.77).

In the story, two secret levels per island: [the Meadow](#the-levels-of-the-meadow), [the Coast](#the-levels-of-the-coast), [the Jungle](#the-levels-of-the-jungle), [the Fortress](#the-levels-of-the-fortress), [the Mountains](#the-levels-of-the-mountains), [the Frozen Coast](#the-levels-of-the-frozen-coast), [the Caves](#the-levels-of-the-caves) and [the Starway](#the-levels-of-the-starway). The test levels, in Free Play:
- "Prueba: el Aplastador" / "Test: the Crusher" (`assets/levels/prueba_aplastador.json`).
- "Prueba: el Gummy del camino" / "Test: the trail Gummy" (`assets/levels/prueba_gummy_camino.json`, written by
  `tools/levelgen/prueba_gummy_camino.py`).

## Files

| File | Role |
|---|---|
| `src/world/systems/Rooms.lua` | the rooms: data, who is in which, what they were like at the start, the reset. No drawing, no sound |
| `src/world/entities/base/CellBlock.lua` | what "moved tile by tile" means (bumped, pounded, pushed; `cellFree`, `tryMove`) the TWINS (`brother`, 0.6.73) and what a magnet does to it (`seenBy`, `magnetNow`, `stepPull`, `sweep`; 0.6.74, reworked in 0.6.76), and the stardust (`dustAt`, `dustNow`, `calledNow`; 0.6.77): the base of the Crusher and of the corner block (0.6.71) |
| `src/world/entities/types/mechanisms/crusher.lua` · `corner.lua` | the Crusher (`crusher`, "Aplastador") · the corner block that turns it (`corner`, "Bloque esquina", 0.6.71) |
| `src/world/entities/types/mechanisms/trailgummy.lua` · `burrow.lua` | the trail Gummy (`trailgummy`, "Gummy del camino") and the burrow it must reach (`burrow`, "Madriguera final") |
| `src/world/entities/types/mechanisms/plate.lua` · `popblock.lua` · `turnarrow.lua` · `types/traps/popspikes.lua` | the pressure plate, the pop block, the arrow, the retractable spikes |
| `src/world/entities/types/mechanisms/echobell.lua` | the Echo Bell: when a rehearsal starts, rings or is cancelled, and the echo (0.6.75); what goes back is `Rooms.photo` / `Rooms.rewind` |
| `src/world/entities/types/mechanisms/magnet.lua` | the magnet (`magnet`, "Imán", 0.6.74): where it looks, whether it is on, the line of points it draws |
| `src/world/entities/types/mechanisms/launcher.lua` · `grate.lua` | the launcher block and the grate (0.6.70) |
| `src/world/level/LevelTiles.lua` | the SOURCES: `Level:setSource`, `sourceOn`, `isSource` |
| `src/world/entities/types/mechanisms/roomreset.lua` | the reset button (`roomreset`, "Botón de reinicio") |
| `src/world/entities/types/mechanisms/crackwall.lua` | the cracked wall with `breakBy = ram` ([traps-and-mechanisms](../entities/traps-and-mechanisms.md#cracked-wall-in-adventure-crackwall-breakby--ram-05323)) |
| `src/states/adventure/AdventureState.lua` | `canResetRoom`, `resetRoom`: UP at the button, the pause option, the transition |
| `src/ui/RoomView.lua` | the camera of a room: the whole room, centred and scaled |
| `src/ui/RoomWipe.lua` | the transition: two walls of Crushers close over the screen (0.4 s), the room is restored behind them (0.2 s), they open (0.4 s) |
| `src/player/PlayerCollision.lua` | generic hook `onHeadBump(pa, level)`: a solid body is told that a player bumped it from below |
| `tools/art/world/make_crusher.py` · `tools/sounds/crusher.py` | art (Crusher, button, transition) and sounds |
| `tools/art/world/make_trailgummy.py` · `tools/sounds/trailgummy.py` | art and sounds of the Gummy and its objects |
| `tools/art/world/make_jungle_puzzle.py` | art of the launcher and the grate (the launcher's sound is in `crusher.py`) |
| `tools/art/world/make_corner.py` | art of the corner block (its sound, `cornerTurn`, is in `crusher.py`) |
| `tools/art/world/make_magnet.py` | art of the magnet and of its line of points (its four sounds are in `crusher.py`) |

## Rooms

- **Data:** level key `rooms`: `[{ id, col, row, w, h, entry: [col, row] }]`, in cells. Without `entry`, the first cell from
  the left where one can stand.
- **Entering** a room (the player's centre) makes its entry the respawn point and forgets the active checkpoint. Dying does
  NOT reset the room. The whole room the player is in stays awake, however big it is.
- **One way only** (`Rooms.close`): once every player's whole box is inside another room, the previous one closes for good.
  Every open cell of its border whose outer neighbour is open gets a gate: a `door` with `shutForever`, solid at once, whose
  leaf falls in 0.25 s. A door that was already there is shut instead of adding another, and its Activator no longer opens
  it. Touching the next room and going back closes nothing (`level.roomNow`). So everything a room needs must be IN it.
- **The camera** (`RoomView`): the whole room, centred, as big as it fits (×0.5 to ×1.5), black outside; the shut gate behind the
  player stays in view. A room that does not fit at ×0.5 is followed without leaving it. Going to the next room glides
  0.6 s. An important sign brings the camera closer (×1) inside the room. To frame less or more, resize the room in the
  editor. Drawing only: the scene goes to its own canvas, one size per level (ONE canvas shared by every entry, released when the size changes), with `WINDOW_W/H` swapped while it is
  drawn.
- **The reset** (`Rooms.reset`): every cell goes back to its value at the start and every object placed in the room is
  CREATED AGAIN from its placement, so nothing old is left (routes, waits, what it carried). An object belongs to the room
  it was PLACED in, wherever it is now. A BOX never leaves its room: at the edge it breaks and comes back at its place. What was born during the game inside the
  room (shots, pieces) goes. Every player in the room appears at the entry, freed from whatever held them.
- **What does not come back:** picked-up stars and lives, checkpoints. A beaten enemy returns marked `counted`: it gives no
  points and no kill again. The stars of a Timer button score once per cell in a room; a running Timer button ends.
- **It is free:** no life, no lost progress. The clock stops during the transition and input is ignored.
- **How the player asks for it:** UP next to the button (its tag shows the icon and the button to press; not while carrying
  something, because UP throws it) or "Reiniciar sala" in the pause, which only appears inside a room.
- **What an object left on the LEVEL** (the Echo Bell: listening, its echo) is taken away by the object itself, in the
  generic hook `onRoomReset(level)`, called just before it is replaced. A new object that writes on the level needs one.
- **Bosses are never replaced** (they belong to their boss zone) and nothing can be reset while a boss fight is on
  (`Rooms.locked`: no tag on the button, no option in the pause). Floods are not restored. The editor warns about both.

## The Crusher

A one-tile cube with no physics (no gravity, wind or belts). Always exactly on a cell when it rests.

| What | Rule |
|---|---|
| Head bump from below | up one tile |
| Ground pound on top | down one tile, with the player riding it |
| Lifted from below with somebody STANDING on it (the echo does it, 0.6.75) | both go up, if the head fits (`riderUp`; under a gap of one tile the rider is moved up to 40 px to fit); if not, it shakes |
| Walking against its side for 0.2 s, on the ground AT ITS LEVEL | one tile sideways; keep pushing for one more every time. One tile higher than the player's floor it is a wall |
| Its Activator changes (ON or OFF) | angry 0.4 s, then charges at 900 px/s towards its arrow |

- **Pushed**, it crosses one-way platforms; it is stopped by anything solid, another Crusher, the edge of its room, and a
  player or an enemy standing in that cell. If it does not fit it shakes and thuds.
- **Charging**, it breaks breakable blocks (not blast-only rock) and goes on until something solid stops it. When it breaks a
  cracked wall (`Entity:ramInto`) it EXPLODES (`burst`): it hurts nobody, breaks nothing else and leaves the way free. It is not solid: it takes 1 from each player it touches, once, and flings enemies.
  Whoever is STANDING on it when it sets off loses the floor, not a heart (0.6.75: an echo may launch the one you are riding, and that is the right place to be; case `montado`). Flying sideways through the row ABOVE
  the player's it only brushes their antennae (11 px, `GRAZE` 16) and does nothing; through their own row, or if they jump, it hits (`roza`).
- **It hits Activators (0.6.70, the user's idea):** a charging Crusher stopped by an Activator hits it, like a head bump (`Crusher:hitAhead`). Not when it
  is pushed or pounded onto one, not without having moved at least one tile (so two Crushers facing each other's Activators stop instead of launching each
  other for ever), and never one of another room. Hitting its own does not launch it again: the change arrives while it is stopping (`settle`).
- **Two that cross (0.6.70):** a charging Crusher whose next cell is taken by another one that is also charging waits for it to pass and goes on. Head-on, or in a ring where each
  waits for the next, they stop side by side.
- **It never crushes anybody:** if it stops on top of a player it waits (state `settle`), not solid, until they leave.
- Two under the same feet or over the same head: only the one under the player's centre moves.
- **It takes up its cell** although it is flagged `flying` (`takesCell`): a broken box or thin ice does not come back inside
  it, it waits until the Crusher moves away (`Level:boxTaken`).
- States: `rest` → `slide` → `rest`; `rest` → `angry` → `charge` → `settle` → `rest`, or `charge` → `burst` (gone until the reset). Props: `dir`, `id` (links, tool Conectar).

## The twins (0.6.73)

Two Crushers with the same number in `twin` ("Pareja", 1 to 9; 0 = none) in the SAME room are brothers. The rule is in the base (`CellBlock:tryMove`).

| What happens | Rule |
|---|---|
| You move one a tile (bump, pound, push) | his brother does the same at once with left and right swapped; up is up and down is down |
| The brother cannot (wall, block, player, Gummy, edge of the room) | he shivers (`twinStuck`) and yours moves ALONE: that is how the distance between them changes |
| Yours cannot | the usual thud; neither moves |
| The brother is in the middle of something (sliding, angry, charging) | neither moves, and pushing on is enough: the distance never changes by accident |
| One above the other | a bump to the lower one or a pound on the upper one: he is in the way, thud. (In code, the brother may enter the tile yours is leaving: `cellFree(…, gone)`) |
| Launched | each on his own arrow and his own link, and only from rest: a switch that changes while they slide (0.15 s) launches none, or only the one that has already stopped. If one explodes, the other is an ordinary Crusher |
| Not exactly two with that number in the room | they are ordinary Crushers; the editor warns |

**Looks:** a knitted hat and scarf (`crusher/twin-Sheet.png`), red, green or purple by pair number. A twin that no Activator moves shows a snowflake (`flake.png`) where the
arrow would be, and the editor does not ask for its Activator. Nothing new travels online: rooms are single player.

## The magnets (0.6.76)

A red horseshoe bolted to its cell, solid, with a mouth on one side (`dir`). **On, it pulls every Crusher in line with its mouth, however far, up to the first wall. Off, it lets go.** Nothing else
moves or stops one. `on` = how it starts; its Activator turns it over, and one Activator can drive several, some on and some off: a lever. The magnet only says where it looks and whether it is on
(`Magnet:pulls`); going to it is in the base (`CellBlock:stepPull`), for types with the trait `magnetic`: only the Crusher. Design: [magnets-rework](../design/magnets-rework.md); why it changed: [history](#decisions-and-history).

| What happens | Rule |
|---|---|
| Switched on | the Crusher leaves at once and goes tile by tile until it touches the magnet or something solid (state `pulled`). It starts gently: from 40 to 320 px/s at 250 px/s² (`gone(t)`, the same at any frame rate) |
| Switched off half way | it stops on the tile it is entering, floating, and is yours again. The first tile takes 0.55 s and two quick hits 0.3 to 0.4 s: **a quick on and off is exactly one tile** |
| Several magnets see it | the closest one, always (`magnetNow`), also on the way: one it passes in front of catches it, and a turn starts gently again. A tie: the one that had it; if none had it, the first in the level's list |
| A player in its way | it pushes them along with their own physics (`sweep`, `Entity.shove`) and never hurts. No room left: it presses (`pressing`, a straining face and a loop sound) and goes on by itself when they leave; switched off meanwhile (or if the magnet of the other side takes over: a lever), it backs to the tile it came from. Going down or up, it moves aside whoever stands under it or rides it with no headroom, towards the side that is free |
| A player one row below | it passes over their antennae (16 px, `GRAZE`, `graze`): it never stops it. Jumping under one parked there is a head bump, as under a block |
| Anything else in its way (a Gummy, a box, an enemy, a closed door) | a wall for as long as it is there |
| A player on top | rides along; hanging rock sweeps them off |
| Held (`holder`) or on its way | bumps, pounds and pushes only thud; so does launching one that is moving |
| Another Crusher in between | does not block the pull (it is iron too): two in a row leave together, and the one behind waits for the one in front without stopping (`behind`). When the first one stops against the magnet the other keeps coming: that is how their distance changes |
| Launched while held | the launch wins. When it stops, a magnet that is on and in line pulls it back |
| Another room | never |

**Looks:** asleep (grey, eyes shut) or awake (red, eyes open), and a line of points runs over everything it calls, up to the first wall (`reachNow`, drawing only); faster while it is calling
somebody, when it also hums (`magnetLoop`). A Crusher that presses against somebody strains (6th frame) and growls (`crusherStrain`, a voice). A Crusher that no Activator launches, in a room with magnets, shows a nut (`iron.png`) where the arrow would be, and the editor does not ask for its
Activator. Rooms are single player: the type list is shared (protocol 209) and the state of the magnet travels, but not the Crusher's straining face (`pressing`). To use magnets online, pack it.

## The stardust (0.6.77)

Design: [Starway](../design/puzzle-rooms-starway.md) (approved by the user, 2026-12-26). The [gravity zones](gravity.md) of the game already draw where their dust goes: up in the light ones, down in the
heavy ones. **A Crusher goes where the stardust goes**, in any level, with nothing to configure (trait `dusty`; only the Crusher). Outside the zones nothing changes: a Crusher floats, as ever.

| What happens | Rule |
|---|---|
| Inside a light zone | it goes up, tile by tile, until something solid or the first cell outside, where it floats. Inside a heavy one, the same, down. The movement is the magnets': same speeds, same way of moving players aside, never hurts (state `pulled`) |
| The zone's Activator is on | the zone turns over: light becomes heavy and heavy light (`Gravity.now`), dust, sound and jump included. A Crusher on its way turns round on the tile it is entering |
| Pushed or launched through a zone | the launch wins; where it stops, the dust takes it. Pushed one tile into a zone, too |
| A magnet and dust | the magnet first; let go by it, the dust |
| Two dusts that push against each other | it floats at the border: it never goes to and fro (`dustNow`) |
| Resting on the dust's floor or ceiling | an ordinary Crusher: it is pushed, bumped and launched as always, and the dust brings it back |

**Looks:** the dust of a column one or two tiles wide is denser, so that it is seen at a glance. A Crusher that no Activator launches, in a room with zones, shows a grain of dust (`mote.png`) where the
arrow would be. Sounds: `airTurn` (a zone turns over, from its centre) and `crusherDust` (it sets off).

## The rehearsal (0.6.75)

Design: [the Caves](../design/puzzle-rooms-caves.md) (approved by the user, 2026-12-25). The Echo Bell of the Echo Temple ([traps and mechanisms](../entities/traps-and-mechanisms.md)), placed in a
puzzle room. **What you do while it listens is a rehearsal; when it rings, the room goes back to the touch and your echo does it for real.** Outside rooms the bell is as it was.

| What | Rule |
|---|---|
| It rings | the room is exactly as when you touched it, with everything half done (a Crusher on its way, the Gummy walking); you are back at the bell, still |
| Plates, gates, magnets, breakable blocks | work as always during the rehearsal, and go back |
| Activators | only take note: the echo is the one who hits them (the user's rule of 0.5.325) |
| The echo and a Crusher | it does what you did (lift, pound, push) to whatever Crusher is in THAT tile at THAT moment; nothing if there is none |
| The echo and a plate | presses it like a player |
| The echo's place | it repeats positions, not things: the Crusher it climbed may be gone and it still climbs |
| Touching the bell again | rings early, but only after stepping away (1.5 tiles sideways or 2.5 up or down): hopping under it does not count |
| Two bells in a room | one listens at a time (the other does nothing meanwhile); touching either sends away the echo that was at work |
| Dying, or leaving with the whole body, while it listens | cancels it and the room goes back (not if the room has already closed behind you) |
| The room's reset | cancels it too; everything as at the start |
| Taken or beaten in the rehearsal | lives and stars stay taken and are not given again, a beaten enemy comes back `counted`; hearts you lost come back |

- **The photo** (`Rooms.photo`): the room's cells, its sources, the state of its thin ice, and every field of every object of the room (also what they keep in tables of their own). `Rooms.rewind` puts
  it all back in the SAME objects, takes out what was born since, and returns what you had in your hands. A running Timer button ends. Bosses are left out, and with a fight on the bell acts as outside a room.
- Both happen when the step is over (`Rooms.later`, run by `Sim.step`): the bell rings in the middle of the list of objects.
- **Hang the bell** two tiles above the floor. On the floor it rang by accident; on a ledge it was a step.
- On screen: a thin blue frame around the room while nothing counts yet, the countdown over the player, and the flash when it rings.
- **The echo has its own light-blue silhouette** (`glow` in `echobell.lua`, `Silhouette.draw` behind it): the monster is almost black and see-through, and against the cave only its face could be seen
  (`ensayo_real`). Only in rooms: the Echo Temple stays as it was, as approved.
- A bell with no floor under it is drawn HUNG: a wooden yoke and two ropes up to the ceiling (`Bell:hungFrom`, `renderBack`; `hung-Sheet.png`, `rope.png`). On a floor, its stone arch, as in the Echo Temple.
- Rooms are single player, and so is the bell: nothing travels.

## The corner block (0.6.71, the user's idea)

A riveted box with two open mouths, moved exactly like a Crusher (both extend `base/CellBlock.lua`). A charging Crusher that goes in through one mouth
comes out through the other and goes on: you build its road first and launch it afterwards.

- **Its shape** is the prop `open`: `up-right` (default), `up-left`, `down-left`, `down-right`. It never turns round: the question is always where to put it.
- **Its closed sides are a wall** to the Crusher. If the cell after the way out is solid, the Crusher stops BEFORE going in; if it closes while the
  Crusher is inside, it waits there and goes on when it opens. Something breakable or a cracked wall at the way out counts as open (`givesToRam`).
- With a Crusher inside, it cannot be moved (`canMove`). Two Crushers for the same corner take turns.
- **The Crusher's arrow does not change** (`run` is where it goes now, `dir` its own): launched again, it leaves in its own direction. In a closed loop of
  corners it stops when it comes back to one it has already used (`seen`).
- Nobody else goes in: to players, boxes and Gummies it is a solid cube. Outside a room the editor warns, as with the Crusher.

## The trail Gummy and its burrow

It waits at the mouth of its burrow. The player prepares the path and then releases it with an Activator. It is not an enemy:
it neither hurts nor is hurt.

| What | Rule |
|---|---|
| Its Activator (or plate) changes while it waits | it sets off towards its `dir`, 140 px/s. A change while it is not waiting is lost |
| Walking | never stops or turns by itself; it falls off edges and goes on |
| A trampoline | launches it, 220 px/s sideways until it lands; also when it walks into the side of one that points up. One being picked up is a wall |
| An arrow, on the ground | it turns where the arrow points |
| A conveyor belt | carries it only while it walks: waiting, it stays in its burrow |
| It EXPLODES | something solid stops it sideways; spikes, lava or an enemy; out of the level; a charging Crusher or a blast (also while it waits). It hurts nobody and breaks nothing |
| 0.8 s after exploding | it is waiting again; what the player prepared stays as it was, so a failure only costs the walk |
| Its centre enters a `burrow` of its own room | solved: the burrow turns ON for good (until the reset) and works what is connected to it, normally the exit door |

- States: `hidden` (until a player enters its room) → `wait` → `walk` → `boom` → `wait`; `walk` → `home`.
- `self.dir` is the only truth about where it goes: `moveAndCollide` changes `vx` and `facing` when it bumps.
- It moves the same at 20 and 60 FPS: the arrow and the landing are solved at the exact point, not at the frame.

## Sources: something that is ON without being an Activator

A type with `source = true` (the plate, the burrow) makes its CELL count as an Activator: `level:setSource(c, r, on, show)` and
everything connected to that cell (`links`, `blockLinks`) follows it like an Activator's (tool Conectar). `sourceOn(c, r)` reads
it. Two things in one cell cannot both be an Activator (editor error). The room reset switches its sources off.

## The objects of the path

| Object | Rule |
|---|---|
| **Pressure plate** (`plate`) | on the empty cell above the floor. Pressed by feet on its middle: players, walking enemies, boxes, bombs, the trail Gummy, a Crusher at rest. Not by what flies, bosses, what is being carried, or fixed mechanisms. `hold` (default): ON while pressed, plus 0.1 s. `latch`: once pressed, until the reset |
| **Pop block** (`popblock`) | a solid cell that holds ONE object (`item`: trampoline, box, small box, bomb). A head bump puts it on top; without room it shakes. The trampoline (`power`) goes back in with another bump, if nobody is on it. A box or bomb is the player's: while it exists the block does nothing, once destroyed it gives another, so a used-up bomb never leaves a room without a way out |
| **Arrow** (`turnarrow`) | on the empty cell above the floor; only the trail Gummy obeys it, walking, in that row. With its Activator ON it points the other way |
| **Retractable spikes** (`popspikes`) | floor or ceiling (`dir`). `out` (default): out while the Activator is OFF; without it, the other way round. Coming out warns for 0.25 s (tips, harmless); going in is immediate. Out, they hurt the player like tile spikes and are a wall of spikes to entities. Not solid |

The arrow and the spikes follow the signal, not its changes: nothing to remember and nothing to reset.

| Object of the Jungle (0.6.70) | Rule |
|---|---|
| **Launcher block** (`launcher`) | a solid cell, meant to be level with the floor. Each time its signal CHANGES it throws up every player standing on it: `power` 2.55 × the jump = 9.5 to 9.9 tiles, no damage, both jumps left. Nobody on it: it fires at nothing. Boxes and enemies stay where they are. States: `rest` → `fire` (0.1 s, the only one that throws) → `spent` (0.3 s) → `rest` |
| **Grate** (`grate`) | bars `height` tiles high, from its cell upwards. Stops players only: the trail Gummy, Crushers (pushed or charging), boxes (thrown ones too), enemies and shots go through. The rule is the generic hook `passes(who)` of a solid body (`Level:bodyAt`, `PlayerCollision`); whoever asks `entitySolidAt` must say who it is, or the bars are a wall to it |

Both work in any level and online: the launch is an ordinary `'launch'` of `interact`, which the client predicts.

## Server / online

A level with rooms is never offered online, whatever its `modes` say (`LevelCatalog.info`): the gates and the reset do not
travel. The reset only exists in single player. The new types raise
`Protocol.VERSION` anyway (205 to 208: the type list is shared); on an online client none of these objects decides anything by
itself (`level.canBreak`).

## The levels of the Meadow

The first puzzles of the story: three rooms each, one new idea per room, daylight, no enemies and no stars; `modes` empty. Both
are written by `tools/levelgen/puzles_pradera.py <level>`, which OVERWRITES the level: once one is edited by hand, take it out of
the script. Design and drawings of the rooms: [puzzle-rooms-meadow](../design/puzzle-rooms-meadow.md).

**El Corral del Aplastador / The Crusher's Pen** (`corral_aplastador`, 68 × 13, par time 2:30):

| Room | Idea | Solution |
|---|---|---|
| 1 | launch it | hit the Activator |
| 2 | put it in its place | push it 4 to 6 tiles, under the cracked ceiling, launch it up and climb through the hole |
| 3 | sideways and up | from the platform push it one tile right, bump it up twice from the floor, launch it |

**El Paseo del Gummy / The Gummy's Stroll** (`paseo_gummy`, 80 × 13, par time 2:30), the Gummy above and the player below:

| Room | Idea | Solution |
|---|---|---|
| 1 | clear its way | open the gate, release it |
| 2 | give it a jump | bump the pop block out, release it |
| 3 | which ones? | the first and third pop blocks out, the middle one IN (it throws it into the ceiling spikes), the gate open, release it |

**Way in** (0.6.81): the tree house in the canopy of `bosque_interruptores` (1-3), SHUT on every side: from the canopy you see the exit and no
door. Under it hangs a stump of FAKE bark (85-86, row 6) on a leaf ledge (row 7): two jumps straight up from that ledge go through the stump and the leaf floor of
the house (`casita_tronco`; crouch on the leaves to leave). Whoever goes on through the canopy, jumping in any way, does not touch the exit (`casita`).
Online the exit does not exist. That level is edited by hand by the user: only the cells around the house were touched. Exact pushes and hits: the tables `CORRAL` and `PASEO` of `tools/tests/puzzle_rules`.

## The levels of the Fortress

Two optional secret levels ([how they open](../story/story-mode.md#the-secrets-secret-exits-splinters-the-groove-and-the-mashup)),
seven rooms each (five until 0.6.71), both at `time` `dusk` like Cantera Dinamita. The Line's first five rooms are edited by hand by the user (2026-12-24),
so the generators of both levels were deleted. Rooms 6 and 7 are ADDED by `tools/levelgen/puzles_fortaleza.py <level>`, which reads the level as it is and
writes only after room 5; it refuses to run twice (`--otra-vez` throws the two rooms away and writes them again: not once they are edited by hand). No
enemies and no stars; `modes` is empty (not offered online). Drawings of the new rooms: [puzzle-rooms-fortress](../design/puzzle-rooms-fortress.md).

**La Prensa Abandonada / The Abandoned Press** (`prensa_abandonada`, 182 × 13, par time 7:00), for the Crusher:

| Room | Idea | Solution |
|---|---|---|
| 1 | aim, then launch | push it down one tile from the platform, hit the Activator: it passes under the pillar and breaks the wall |
| 2 | it also WEIGHS | bump it up one tile, push it along the ledge over the lava, pound it down to the floor and push it onto the plate: the door stays open only while something is on it |
| 3 | the launch carries the weight | there is no ledge to push it along: pound it down to the floor and launch it over the lava; it stops against the step, on the plate |
| 4 | one opens the way for the other | pound the first one down in line with the exit; push the second one under the cracked ceiling and launch it up; upstairs is the Activator of the first |
| 5 | one Activator, two Crushers | push the upper one over its cracked floor; the first hit opens the hole and carries the lower one to the end; go down, pound it in line with the exit, hit again |
| 6 | it only knows how to fall | push the corner block off the platform until it hangs under the Crusher, pound it down three rows, launch: it falls, turns and breaks the wall |
| 7 | the whole road | the lower Crusher under the crack, the lower corner under it too in another column, the upper corner over that column and bumped up one row; the plate on the ledge launches both, and it works only ONCE (`latch`): a failed launch means the reset |

**Línea de Montaje / Assembly Line** (`linea_de_montaje`, 204 × 15, par time 7:30), for the trail Gummy (it walks above, the
player works below):

| Room | Idea | Solution |
|---|---|---|
| 1 | prepare everything first | the trampoline of the pop block and the gate, then release it |
| 2 | two gates at once | turn the belt, the small box on one plate and yourself on the other |
| 3 | the Crusher as a bridge | push it along the drop-through platforms, drop into the pit and bump it up into the gap of the floor (the last bump, from the platforms) |
| 4 | walk with it | hide the spikes in turns from the plates below, jumping over the trap plate in the middle |
| 5 | everything together | bridge, belt, pop block, arrow back along the upper floor and spikes |
| 6 | the belt does your job | leave the box at the start of the belt, release, run over the duct to the last plate: the box hides each pair of spikes as the Gummy arrives |
| 7 | the brake | release it; it opens your door and marches on the spot against a belt; box on the long belt, trampoline out, and `B` turns both belts |

Exact pushes and hits: the tables `PRENSA` and `LINEA` of `tools/tests/puzzle_rules`.

**The prize:** each level gives a puzzle PIECE the first time it is finished; the two make the island's picture in the PUZZLES
tab of the Collection ([story-mode](../story/story-mode.md#the-puzzles-tab)).

**Limits learned while building them** (for the next islands): steps of at most 2 tiles (3 is the exact limit of the double
jump); a small box breaks when it falls more than about 2 tiles; `crackwall` is anchored at its BOTTOM row; the pit of a bridge
Crusher needs a floor at most one row below (the last bump failed at 20 FPS from two): the user covered the pits with platforms; a room whose exit is a `hold` door must not let the player
wait beside it for something that arrives on its own (a Dispenser was dropped from room 3 of the Press for that).

**Rules rooms 6 and 7 taught** (0.6.71):
- What a belt carries has to be measured with the box fully at rest before the hit, not only right after the preparation: a pair of spikes had 0.05 s to
  spare (`margen_linea` asks for 0.2 s before and after, at 60 and 20 FPS).
- A pound needs a jump, so it needs headroom. A drop-through platform above a block does NOT prevent it: a hop of up to 4 frames pounds from below the platform.
- **What can be launched twice can be placed by hand in between.** An Activator is a second chance to skip half of the road; where the whole road is the
  puzzle, launch with a `latch` plate, off the way (Press 7, 0.6.72).
- An Activator on the way up is hit by accident while climbing: keep it off the route.
- What turns a Crusher works wherever it can be pushed: look at EVERY open column and row it can reach, not only the ones of the solution. Press 7 opened from
  the left of its lower floor, without the crack or the second Crusher (review before 0.6.71); a wall and a taller pillar close it (`atajo_prensa_7`).

**Records:** the best time and the Free Play ghost of the five-room levels are forgotten once (`Save.RETIMED`, [save-data](../architecture/save-data.md)): a
seven-room run could never beat them. Grade, points, piece and progress stay.

## How to make a puzzle level

1. Editor → Mecanismos → **Sala de puzle**: drag (a click = one screen). Drag the arrow to move its entry.
2. Put a **Botón de reinicio** inside, next to the entry, and the Crushers with their Activators (tool Conectar).
   A Crusher WITHOUT an Activator still needs its own `id`: without one it obeys number 1. The editor numbers them; a generator
   must do it itself (`Puzzle.ident` in `tools/levelgen/puzles_lib.py`).
3. Cracked walls with "Se rompe con" = Embestida, `rows` × `cols` tiles.
4. Look at Avisos: overlapping rooms, a bad entry, a room without a button, a Crusher or a button outside every room, a
   connection from one room to another (also an ON/OFF block left unlinked, which obeys the nearest Activator), a boss or
   flood inside, a trail Gummy outside every room or in a room without a burrow, a plate or burrow that moves nothing, two
   Activators in one cell.
5. Write the solution as a test. `tools/tests/puzzle_rules` has one per room of the two test levels (`SOLUTION`, `TRAIL`), run
   with a real player. `level_solve` does not move objects: `EXPECT=no` proves there is no way round, `RAM=1 CRUSHERS=no` (or `=col,row;…`,
   where each one ends) or `DOORS=all` that the solved rooms can be crossed.
6. A path for the Gummy: a trampoline of power 1.5 keeps it 1.1 s in the air, 257 px high, and lands it 3 columns ahead.

## The levels of the Coast

Four rooms each, a little harder than the Meadow's: you cannot be in two places, so something has to do your job. Daylight, no enemies, no stars;
`modes` empty. Written by `tools/levelgen/puzles_costa.py <level>`, which OVERWRITES the level: once one is edited by hand, take it out of
the script. What the generators share is `tools/levelgen/puzles_lib.py` (class `Puzzle`). Drawings of the rooms: [puzzle-rooms-coast](../design/puzzle-rooms-coast.md).

**El Muelle del Aplastador / The Crusher's Pier** (`muelle_aplastador`, 110 × 14, par time 3:20):

| Room | Idea | Solution |
|---|---|---|
| 1 | leave something in your place | push the box onto the plate |
| 2 | hold the gate for it | box on the plate, then launch the Crusher through the open gate |
| 3 | the weight is up there | push the Crusher under the cracked shelf, launch it up, push the fallen box into the pit |
| 4 | everything has its weight | box into the pit, pound the Crusher down two rows, launch it over the water onto the far plate |

**El Rumbo del Gummy / The Gummy's Course** (`rumbo_gummy`, 107 × 13, par time 3:20), the Gummy above and the player below:

| Room | Idea | Solution |
|---|---|---|
| 1 | turn it round | turn the arrow, release it |
| 2 | change your mind on the way | release it, and turn the arrow once it has stepped on the far plate |
| 3 | the way it falls | trampoline out, arrow turned, release: it flies over the gap and falls through it coming back |
| 4 | all of it | trampoline out, arrow turned, release, and turn the arrow again after the plate |

**Rules these rooms taught** (all measured by `puzzle_rules`):
- A door that asks for a WEIGHT needs `stay = false`. By default a door stays open, and one step on the plate opened it for good: no box needed.
- The way from the plate to its door has to be longer than the door takes to close (5 columns are enough; from 3, with crouched jumps, 1 to 7 tries of 700 got under it: `agachado_muelle`), or the player is the weight.
- A Crusher at rest also presses plates: where it must not be the weight, put it on a post, or the plate in a pit under a roof one row high.
- A sign never goes under an Activator: a jump there launches the Crusher. (Since 0.6.81 only four rooms have a sign.)
- Water deeper than one tile needs a step at each side. Two strokes from the bottom, badly timed, stop 5 px short of the bank.

**Way in** (0.6.81): the lifeguard hut over the big pool of `playa_rebotes` (2-1), a hut on stilts with its shutters down: nothing says there is an exit in it. Its front
(decoration `lifeguard_hut`, [decorations](../art/decorations.md)) fades only when you are inside (`cabana_fachada`). Its wall is on the left and you get in from the RIGHT, from
the walkway, by the step over it; going forward nobody touches it (`cabana`). That level is edited by hand by the user, and saves remember the extra lives
already taken by their position in `entities` (`vida_playa`). The second level opens by finishing the first.

## The levels of the Jungle

Four rooms each: one thing sets off another. No enemies, no stars; `modes` empty. The Safari is written by `tools/levelgen/puzles_jungla.py safari_gummy`, which
OVERWRITES the level, like the Coast's. The Ruins are edited by hand by the user (2026-12-25), so they were taken out of the script. Drawings of the rooms: [puzzle-rooms-jungle](../design/puzzle-rooms-jungle.md).

**Las Ruinas del Aplastador / The Crusher's Ruins** (`ruinas_aplastador`, 114 × 26, par time 3:20). Rooms 1 to 3 are nine rows lower than room 4: you climb
out of them on the launcher.

| Room | Idea | Solution |
|---|---|---|
| 1 | it hits too | pound the Crusher down twice, launch it: it hits the Activator you cannot reach |
| 2 | one launches the other | move the second over the crack and out of the first one's row; one hit does both |
| 3 | the launcher | bump the Crusher up twice, launch it, stand on the stone face before it hits the far Activator (two launchers side by side on one Activator; the user gave the second its own number and link, 0.6.71) |
| 4 | everything | the first Crusher under the cracked ceiling, the second bumped up twice; one hit opens the ceiling and fires the launcher |

**El Safari del Gummy / The Gummy's Safari** (`safari_gummy`, 127 × 13, par time 3:20):

| Room | Idea | Solution |
|---|---|---|
| 1 | one switch, two spikes | hide the first, release it, hit the switch again while it walks between them |
| 2 | it goes where you cannot | it passes the grate and its plate opens your door; go over and turn the arrow |
| 3 | the race | release it, overtake it and hide the spikes at the end of your corridor |
| 4 | taking turns | spikes, release, door, arrow, door, last spikes (0.8 s to spare walking, 1.2 s running) |

**Rules these rooms taught:**
- A Crusher is a step too. It only moves sideways at floor level, so check the heights its own column allows: `peldano_ruinas` and the `CRUSHERS=` lines of the battery.
- The camera shows 40 columns at most in 16:9, the shut gate of the entrance included: 39 is the widest room seen whole.
- `depth` (the darkness of the underground) hides the switches: an indoor room gets a back wall with windows instead.

**Way in** (0.6.81): a ledge UNDER the upper path of `rio_revuelto` (3-2), walled in: you see the exit and no way to it, and the crack beside it only drops to the lower path. The way in is a stretch of
breakable bricks in the path above (142-143, rows 14-15): ground pound. `level_solve GOAL=secret_exit` needs `BREAK=1`. Going forward nobody touches it (`repisa`), and the end of the ledge is a
drop-through platform, so whoever falls in can leave (`repisa_sale`). That level is edited by hand by the user: only the cells around the ledge were touched. The second level opens by finishing the first.

## The levels of the Mountains

Five rooms each, all with the twins, `twin = 1` in every room. No enemies, no stars; `modes` empty. Written by `tools/levelgen/puzles_montana.py <level>`, which OVERWRITES the
level. In that script each room IS its drawing, letter by letter, the ones the user approved: [puzzle-rooms-mountains](../design/puzzle-rooms-mountains.md).

**El Glaciar de los Gemelos / The Twins' Glacier** (`glaciar_gemelos`, 145 × 16, par time 4:10):

| Room | Idea | Solution |
|---|---|---|
| 1 | the other way round | push yours right three tiles: he goes left, under his Activator; launch |
| 2 | the stepping stone | bring yours down to the floor and under the rock, out over the crevasse: he comes down and left and is the second step |
| 3 | the distance | push yours AWAY first: his chamber ends and he stays, two tiles gained; then right, and launch |
| 4 | both at once | lead him under the hanging block; there he cannot go up, so yours rises alone to its Activator; the plate launches both |
| 5 | everything | raise yours alone one tile too far, come down so that he drops out of his rocks, bring him left: he is your step and breaks the exit. Launched without dropping him, he stays against the rock on his right |

**La Expedición del Gummy / The Gummy's Expedition** (`expedicion_gummy`, 142 × 14, par time 5:00). The Gummy walks above; the brother is up there with it:

| Room | Idea | Solution |
|---|---|---|
| 1 | the bridge | push yours until he is over the hole, pound it until he fills it |
| 2 | his ceiling | raise yours twice first (he already touches his), or it reaches the floor before he reaches the hole |
| 3 | three things at once | in his hole he cannot move sideways: yours goes alone onto one plate and you stand on the other |
| 4 | the same bridge twice | while the Gummy walks between the arrows, lift the bridge, carry it to the second hole and turn the arrow |
| 5 | everything | the bridge, then up to his ceiling: yours ends in line with its Activator; launched, he flies over the Gummy and breaks the wall |

**Rules these rooms taught:**
- Anything a brother may stand on or stop at changes the distance. In rooms with a launch, every placement that keeps the first distance was tried (`unica_glaciar`).
- **How far one really jumps:** 3 tiles walking and 4 running is what a player does; it is NOT the limit. Walking off the edge keeps both jumps, so a LATE double jump (fall a little, jump, jump again
  as late as possible) crosses 6.9 tiles at the same height at 60 FPS, 7.1 at 240, and about 0.45 more for every tile the landing is lower (9.5 from six tiles up). A crevasse that must not be
  jumped: 8 tiles, and nothing high to run off before it. A step on the near side lets out whoever falls in (`grieta_glaciar`, `atajo_glaciar`).
- Better than a longer gap: make the shortcut useless. In Glacier 5 one can still fly to the far side, but the brother that was not dropped cannot reach the wall.
- `level_solve` counts a goal column as reached from 0.9 tiles away: next to a crevasse, aim two columns past its edge.
- Ice has almost no friction: floors and platforms where blocks are pushed are snow and planks.

**Way in:** the OLD CABLE CAR inside the cave of the extra life of `el_teleferico` (5-2): you get to the cave from the other cabin, when it is at the bottom, or by dropping close to
the cliff; the cabin goes down to the secret exit and never stops, so nobody is trapped (`cabina_vieja`). No sign shows it since 0.6.81. Only solid
rock was emptied and one block added (73,18); the cabin is LAST in `entities` (`vida_teleferico`). `level_solve` cannot ride cable cars. The second level opens by finishing the first.

## The levels of the Frozen Coast

Five rooms each, all with magnets. No enemies, no stars; `modes` empty. Written by `tools/levelgen/puzles_costa_helada.py <level>`, which OVERWRITES the level. Each room IS its drawing, the
ones the user approved: [magnets-rework](../design/magnets-rework.md) for Shipyard 1, 3, 4 and 5 and Stowaway 2 and 5 (0.6.76), [puzzle-rooms-frozen-coast](../design/puzzle-rooms-frozen-coast.md) for the other four
(the class `Drawn` of `puzles_lib.py`, shared with the Mountains; a door whose letter is in several cells needs them all).

**El Astillero Helado / The Frozen Shipyard** (`astillero_helado`, 141 × 16, par time 4:30):

| Room | Idea | Solution |
|---|---|---|
| 1 | it comes to you | call it, switch the magnet off, lower it two tiles, launch. The two Activators are behind the magnet, where no launch can hit you |
| 2 | the ferry | switch the upper magnet off, lower the Crusher three tiles while riding it: the lower magnet carries you both over the pit |
| 3 | the crane | one magnet pulls left and one right: park it exactly over the Activator in the floor and drop it. Dropped in the wrong place, the reset |
| 4 | two at once | the exit needs both Activators and `B` drops both Crushers. They hang 8 apart and the buttons are 5 apart: send them to one side until the first one stops and the other is 5 away, then carry the pair |
| 5 | everything | lower it to the row of the left magnet, park it by the post, ride it down ONE tile, switch again (the magnet at the bottom of the pit sleeps while the left one is awake), lower it another, cross with it, switch that magnet off, lower it two more, back to the bank, launch. Without that switch the pit magnet, closer, takes the ferry down: no harm, reset |

**El Gummy Polizón / The Stowaway Gummy** (`gummy_polizon`, 148 × 18, par time 5:00). The Gummy walks above and the Crushers are its floor:

| Room | Idea | Solution |
|---|---|---|
| 1 | into the hole | one lever, two magnets: over the hole, then down into it |
| 2 | two holes and a stop | a magnet in the ceiling, just short of the far hole, holds `T` while the first one drops: let it pass, wake the magnets, bring it back over the hole: A A C C A |
| 3 | the trapdoor | release the Gummy and lower the trapdoor while it is far away on the right, so that it falls in walking left |
| 4 | one lever moves everything | release the Gummy, wait until it has crossed the first bridge, and only then take the ferry (same lever); turn the arrow from the other side |
| 5 | everything | release the Gummy, wait until it has crossed the trapdoor, `A` (lowers the trapdoor to the hole below, and wakes the stop over the plate), `C` (sends the other one to the plate). `A` works from 4 to 14 s after the release |

**Rules these rooms taught:**
- **With levers, count what mashing solves.** A search over random layouts, played with every order of hits and also with hits in the middle of a trip, found the ones that thinking solves and
  mashing does not (`palancas_polizon`, `loco_*`: 20 random hits per game; in 115 games Shipyard 3 opened once, Shipyard 4 never, Stowaway 2 and 5 five times each).
- **A Crusher that can be parked anywhere is a crane.** Either that is the room (Shipyard 3 and 4), or the switch is a lever that always pulls to one side or the other (Stowaway 2 and 5), and then the
  room needs a stop: another magnet, closer.
- A pit crossed by a ferry: 9 or 10 tiles wide, with a step that lets you out on the near side only (`foso_astillero`: the longest jump crosses 7.6).
- **Launching from the wrong place must not hurt.** The Activator that launches is BEHIND the line of fire (`golpe_astillero`: every free cell of the exit side in rooms 1 and 5). With it above the exit
  floor there was always one more place from which it hit.
- **Whoever gets off early must be able to get back.** The exit floor of room 5 was a trap without a button for anybody who jumped off the ferry on that side (`vuelta_astillero`).
- What pushes a player does the pushing itself: `yieldsToPlayers` while `pulled`, so that the player's own physics neither pushes back nor counts anybody as crushed (`iman_estorbo`, random play around
  four moving Crushers).

**Way in:** a HOLLOW ICEBERG behind the Gust that never moves, in `tempanos_a_la_deriva` (6-2). It is behind you: since the user's edit of 0.6.82 (three more Gusts, two floes) the way
in is to DROP from high up, close to the ice (`iceberg_hueco`: 6 to 7 of 10 tries; from the floe 1 to 3, swimming none; the user, 2026-12-30: "only from above is fine"). Going forward never touches it.
The trampoline of that pool is now on its far wall, (61, 20): without one nobody got out of it (0 of 30). No sign shows it since 0.6.81. Only solid ice was emptied, with a back wall of
ice bricks (`bgTiles`; `vida_tempanos`). 6-2 has no bots. The second level opens by finishing the first.

## The levels of the Caves

Six and five rooms, all with an Echo Bell: the REHEARSAL. No enemies, no stars; `modes` empty. Written by `tools/levelgen/puzles_cuevas.py <level>`, which OVERWRITES the level. Each room IS its drawing, the
ones the user approved: [puzzle-rooms-caves](../design/puzzle-rooms-caves.md). The script refuses to write a level with a decoration in the air, in the rock or on something that must be seen (`Echo.dress`).

**El Campanario Hundido / The Sunken Belfry** (`campanario_hundido`, 152 × 24, par time 5:00):

| Room | Idea | Solution |
|---|---|---|
| 1 | in two places at once | rehearse standing on the plate; then launch the Crusher while your echo holds its gate |
| 2 | no way back | pound the Crusher down to the row of the wall; rehearse falling into the well and hitting its Activator |
| 3 | the lift | rehearse lifting the Crusher from below, after a wait; be on top of it when your echo does |
| 4 | the step that isn't there any more | rehearse climbing the lifted Crusher to the Activator; then pound it to the bottom, in front of the other one |
| 5 | the door it remembers | with the Crusher on the plate, rehearse going in; then take it off the plate and over the bump |
| 6 | everything | first bell: your echo lifts you; second bell: rehearse the well, then ride the Crusher down to the row of the wall |

**El Gummy Espeleólogo / The Caving Gummy** (`gummy_espeleologo`, 140 × 24, par time 5:30). Released before touching the bell, the Gummy goes back too: your echo is in step with it:

| Room | Idea | Solution |
|---|---|---|
| 1 | four feet | two plates, one for each spike: your echo on one, you on the other |
| 2 | four hands | each Activator hides one spike and brings out another: hit it with the Gummy in between; the one in the well is for your echo |
| 3 | the bridge is the ladder | rehearse climbing the lifted Crusher to the release; then pound it back into the Gummy's floor before your echo gets there |
| 4 | hold first, hit later | your echo holds the plate until you are through the gate, and then falls into the well; you drop the second Crusher |
| 5 | everything | lift the Crusher, release the Gummy and stand on the plate, all in one rehearsal; then ride it up to the ledge |

**Rules these rooms taught:**
- What a rehearsal must reach has a whole row to spare: five drawings asked for a perfect double jump, impossible at 20 FPS.
- What must NOT be reached without the echo is at least 4 rows up, or at the bottom of a well (`directo_campanario`, `directo_espeleologo`; the `level_solve` lines, one per room).
- **Wherever there is no way back, there is a reset button** (`r` in the drawings), not only at the bottom of a well: also past a gate that can shut, or a ledge you drop from (`boton_espeleologo`).
- Once the room is solved the player waits by the exit: nothing launched may hit them there (`espera_campanario`).
- Random play cannot open any of them (`azar_*`): the echo repeats what you did, so it needs to have been thought.

**Way in:** a FLOODED CHAMBER under the tank of `cavernas_cristal` (7-1). Everybody dives there to hit the switch in its left corner; in the opposite one, under the ledge of the Gust, some steps go down to the
top of a drowned belfry (`campanario_ahogado`: from anywhere in the tank, and back up). Since 0.6.81 the steps are plugged with FAKE rock (166-168, row 29; 165-167, row 30): the bell and the exit are seen
under the floor of the tank, not the way down. All the rock around is waterlogged, because the water tints the fake cells and a dry neighbour gave the plug away. No sign (`vida_cavernas`). 7-1 is online only as a race and has no bots. The second level opens by finishing the first.

## The levels of the Starway

Six rooms each: gravity zones and Beep Blocks, that is, **deciding when**. No enemies, no stars; `modes` empty; always night, with full light. Written by `tools/levelgen/puzles_estelar.py <level>`, which OVERWRITES the
level. Each room IS its drawing, the ones the user approved: [puzzle-rooms-starway](../design/puzzle-rooms-starway.md). The crystals follow the level's music (*Starway*: the colours swap every 4 s, the first is pink). The script refuses to write a
level with a decoration in the air, in the rock or on something that must be seen (`Star.dress`).

**Las Esclusas Estelares / The Star Locks** (`esclusas_estelares`, 156 × 60, par time 5:30):

| Room | Idea | Solution |
|---|---|---|
| 1 | it goes where the dust goes | the column on the right has a roof halfway up: jump over the Crusher and push it into the one on the left, then launch it from the top |
| 2 | count how many go underneath | the shaft is heavy and piles them up: the one with the arrow goes in last, third from the bottom |
| 3 | the locks | launch it about half a second before the change, so that it is between the two locks when they swap; any later and the hole of heavy air takes it (0.8 s good out of every 8) |
| 4 | the siding | put the first one in the column and turn the air over: it comes out at the top and stays there. The second goes under the crack |
| 5 | two shafts, one shot | the crystals let them down one floor per phrase: send the one with the long way down two phrases earlier; the plate launches both, once |
| 6 | everything | light air, both to the ceiling; launch the first along it until the second stops it; turn the air over while the pink crystals are there, launch from them |

**El Gummy Astronauta / The Astronaut Gummy** (`gummy_astronauta`, 196 × 80, par time 5:30):

| Room | Idea | Solution |
|---|---|---|
| 1 | the moon jump | in light air a trampoline throws eight tiles: only the middle block drops the Gummy on the islet |
| 2 | turn it over halfway | three hits, each while the Gummy is between two jumps: heavy for the low ceilings, light for the wide pit |
| 3 | on the beat | the plate releases it, once: press it just before the pink ones light up (1.1 s out of 8) |
| 4 | the floors take turns | the same (1.0 s out of 8), and the lever twice: once on the way there and once on the way back |
| 5 | hold it for me | release the Gummy: walking against the belt it keeps the air of both columns light. Climb, turn the belt round, and push the Crusher: when the Gummy leaves the plate it sinks into the hole it has to cross |
| 6 | everything | the Gummy's air and the air below are always opposite: leave the Crusher under the gap, release on the beat, and one hit for the low ceiling also lifts the Crusher into the gap |

**Rules these rooms taught:**
- **Rooms with a beat cannot be checked with `level_solve`** (the search multiplies by every moment of the clock). Instead, `directo_*` floods the room from its entrance counting crystals, planks, spikes and Crushers as open: only the
  cracked wall and the door may be left. It is stricter, and instant.
- **Timing windows are measured, not guessed** (`momento_*`: every tenth of a second of the 8 s of the beat). None under 0.8 s, and with the idea missing, none at all.
- **A miss must cost something** (the review: with an Activator, a failed walk was free and hitting it without stopping always opened Astronaut 3, in 14 to 29 s). In the rooms that depend on the beat (Astronaut 3, 4 and 6) the Gummy is
  released with a ONE-USE plate on a plank: a wrong moment costs the reset (`aporrea_astronauta`). What is left is luck: one press in eight in Astronaut 3, fewer in the other two.
- **A person looks for the button on foot** (`boton_*`): after a while of random play, and from every place with no way back, somebody who walks, jumps and crawls reaches a reset button or the exit.
- A light column is also a way up for the player (jumps twice as high): count it when closing a room.
- Launchers one step away from their Crusher cost a heart on the first sensible try (`prueba_*`): keep them apart, or behind it.

**Way in:** the GREAT TELESCOPE on the roof of the Observatory's tower (`observatorio_estelar`, 8-3): a hollow brass tube that sticks out to the left while the way on is to the right. Its mouth is open to the roof; its side fades
when you go in ([decorations](../art/decorations.md)) and shows the hatch it points at, where the secret exit is. No sign gives it away since 0.6.81. Only empty sky was used (28 cells: the bricks one walks on, and
the exit) (`gran_telescopio`: in from the whole roof and out again; `vida_observatorio`). 8-3 is online only as a race and has no bot graph. The second level opens by finishing the first.

## Tests

`tools/tests/run.sh puzzle_rules` (rules, reset, button, pause, the solutions of the test levels and of the fourteen rooms of the
Fortress, the six of the Meadow, the eight of the Coast, the eight of the Jungle, the ten of the Mountains, the ten of the Frozen Coast, the eleven of the Caves and the twelve of the Starway: `prensa_1..7`, `linea_1..7`, `corral_1..3`, `paseo_1..3`, `muelle_1..4`, `rumbo_1..4`, `ruinas_1..4`, `safari_1..4`, `glaciar_1..5`, `expedicion_1..5`, `astillero_1..5`, `polizon_1..5`, `campanario_1..6`, `espeleologo_1..5`, `esclusas_1..6`, `astronauta_1..6`, each in a new level, and `seguido_prensa`, `seguido_linea`, `seguido_corral`, `seguido_paseo`, `seguido_muelle`, `seguido_rumbo`, `seguido_ruinas`, `seguido_safari`, `seguido_glaciar`, `seguido_expedicion`, `seguido_astillero`, `seguido_polizon`, `seguido_campanario`, `seguido_espeleologo`, `seguido_esclusas`, `seguido_astronauta` (these six after a careless try and a reset): all in order in the same
level, as a person plays them; `enlaces`: nothing obeys a source of another room; ways round: `atajo_prensa`, `atajo_prensa_7`, `mano_prensa_7`, `unica_prensa_7` (every placement of the pieces of Press 7, launched: only those that use all of them open it), `techo_entero`, `tabla_muro` (down through a plank with a wall overhead), `peso_muelle`, `peldano_ruinas`, `cruce_ruinas`; crouched under the gate: `agachado_muelle`; out of the water: `orilla_muelle`; the tree house, the hut and the ledge: `casita`, `cabana`, `repisa`, `repisa_sale`; the Jungle's objects: `golpea`, `lanzador`, `reja`; the corner block: `esq_giros`, `esq_pared`, `esq_corro`, `esq_mover`, `esq_espera`, `esq_dos`; the twins: `gemelo_mueve`, `gemelo_solo`, `gemelo_espera`, `gemelo_viudo`, `gemelo_encima`, `gemelo_lanza`, `gemelo_reinicia`; the Mountains: `unica_glaciar`, `grieta_glaciar`, `atajo_glaciar` (the late double jump at 20, 60, 144 and 240 FPS), `prisa_expedicion` (room 4 without the arrows: too late), `cabina_vieja`, `vida_teleferico`; the magnets: `iman_llama`, `iman_sujeta`, `iman_apaga` (off: at most one tile more), `iman_toque` (a real double hit: one tile), `iman_ritmo` (the same tile at the same second at any frame rate), `iman_empuja`, `iman_antenas`, `iman_rincon`, `iman_palanca`, `iman_gordo`, `iman_monta`, `iman_linea`, `iman_fila`, `iman_dos`, `iman_lanza`, `iman_reinicia`, `iman_estorbo` (random, `SEED=n`); the Frozen Coast: `golpe_astillero`, `vuelta_astillero` (back up from the exit floor), `trampa_iman` (the wrong first tries), `loco_astillero_3`, `loco_astillero_4`, `loco_polizon_2`, `loco_polizon_5` (random hits, `GAMES=n`), `palancas_polizon`, `foso_astillero`, `directo_polizon`, `momento_polizon`, `iceberg_hueco`, `vida_tempanos`; the Starway's way in: `gran_telescopio`, `vida_observatorio`; crouched under anything solid: `agachado_debajo`; the Fortress's new rooms: `margen_linea` (spare time of the spikes), `reintento_linea` (again without the reset), `tunel_linea` and `hueco_linea` (no way round); doing things too early or too late: `directo_*`,
`alreves_safari`, `lento_prensa`, `lento_linea`, `lento_paseo`, `lento_costa`, `lento_jungla`, `lento_glaciar`, `lento_expedicion`, `lento_astillero`, `lento_polizon`, `lento_campanario`, `lento_espeleologo`, `lento_esclusas`, `lento_astronauta`; at 144 FPS, `rapido_astillero`, `rapido_polizon`, `rapido_campanario`, `rapido_espeleologo`, `rapido_esclusas`, `rapido_astronauta`; the Starway: `directo_*` (sealed), `prueba_*` (sensible first tries), `momento_*` (how long the good moment lasts), `solo_astronauta` (every combination, and without the idea), `aporrea_astronauta` (hitting the release without thinking), `pozo_esclusas` (crouched on the Crusher that goes down the shafts of Locks 5), `azar_*` and `boton_*` (random play: `RUNS`, `SECS`, `SEED`); the rehearsal: `ensayo_*`, and `ensayo_real` with the real screen; photos of the rooms of any level as they look on entering: `SHOT=1 CASE=salas LEVELS=id,id`; random play in the Caves: `azar_campanario`, `azar_espeleologo`, `RUNS`, `SECS`, `SEED`). The whole suite takes minutes: in five parts at once, `run.sh batch "puzzle_rules PART=1/5" … "puzzle_rules PART=5/5"` · `editor_open ROOMS=1` · the `level_solve` lines of `tools/tests/battery.txt` (whole levels and room by room) ·
`story_flow` `secreto_puzle` and `piezas_premio` (the Fortress; `tiempos`: the forgotten times and ghosts, alone with `ONLY=tiempos`; the Meadow's end in `_1`, the Coast's in `_2`, the Jungle's in `_3`, the Mountains' in `_5`, the Frozen Coast's in `_6`, the Caves' in `_7`, the Starway's in `_8`; alone: `ONLY=secreto_puzle ISLA=pradera`) · `collection` `piezas_puzle`.

## Decisions and history

- **The rooms lost their signs (the user, 2026-12-30, 0.6.81).** Every room had an important one; the user: signs "explain a whole mechanic that can be worked out". 75 of the 79 are gone. The four left say what cannot be seen: the first room (`pen_1`), the
  reset button (`pen_2`), the trail Gummy (`stroll_1`) and the bell's rehearsal (`belfry_1`). `Puzzle.room` in `puzles_lib.py` writes a sign only for the keys in `SIGNS`, so building a level again does not bring them back.
  **To be judged by the user:** whether any room, above all in the Starway, is not understood without its sign.
- **The ways in were in plain sight, and signs pointed at them (the user, 2026-12-30).** Liked: the Temple of Weights (you see that there IS an exit, not how to reach it) and the telescope. Chosen: a DIFFERENT disguise for each of the
  four open exits, over the same fake wall in all of them. The audit: [signs-and-secrets-audit](../design/signs-and-secrets-audit.md).
- **The independent review of 0.6.77 found:** Astronaut 3 opened by mashing (above); crouched on the Crusher that goes down a shaft of Locks 5, a crystal turning solid pushed the player INTO it and cost a heart (what a block
  pushes out never ends inside a solid body now: `boxFree` in `LevelTiles.lua`, `pozo_esclusas`); dust pressing a Crusher against a player, with a magnet waiting round the corner, made it go to and fro (`polvo_iman`); and three signs
  that said too much or misled (Locks 3 and 6, Astronaut 2). It found no other way through a room, and no place without a button. Left as it is: whoever pushes a launched Crusher behind its Activator and stands in front of its arrow is hit.
- **Through a cracked wall, crouching (found and fixed in 0.6.77).** Crouched on a drop-through platform with a cracked wall one tile above, holding down: on dropping, the player stood up INSIDE the wall, which counts as being
  crushed, and came out on top of it, that is, past the wall for one heart. It worked in the last room of the Corral and of the Press too (always at 144 FPS), and random play found it in Locks 4. Whoever has something solid just
  above now stays crouched (`PlayerAdventure:roofOver`, [player](player.md)); `tabla_muro` and `techo_entero` check the three levels at 20, 60 and 144 FPS. It also closes the older debt of standing up under a Crusher, a magnet,
  a grate, a door… (`agachado_debajo`: 60 of 160 cases took a heart before, none now).
- **The rehearsal (2026-12-25).** With the bell as it is in the Echo Temple, what you pushed stayed pushed and the bell was a free trip home, so in a room everything goes back. A first version froze
  the plates while it listened; one room could then be left entirely to the echo, so plates work as always. The photo keeps the same objects instead of creating them again, as the reset does: a reset
  forgets where the Gummy was walking.
- **The Gummy waits until it is released** (the user: "let the Gummy wait, and with a button or something you let it through
  after preparing its path"). It is a type of its own: the normal Gummy pauses and turns round at walls.
- The review before 0.6.62 (2026-12-24) found: a new camera canvas per entry piled up in video memory (~29 MB each); a broken
  box from a pop block came back by itself (a box with `respawn` 0 now ends spent, which also gives the Dispenser its broken
  boxes back); half of the arrows over a conveyor belt were ignored, because the belt moves the Gummy in its own step (it now
  looks from where the last step ended); and a level with rooms was offered online unless its `modes` was empty.
- Found while building step 2: launched by a trampoline that points left, it ended inside the stretched pad and exploded; the
  launch now leaves it outside the pad's box on every side.
- **After playing step 1 (the user, 2026-12-24):** a Crusher one tile above your floor must not be pushed ("it looks odd and
  cancels some mechanics", such as lifting it from under drop-through platforms); it must explode after breaking the wall
  ("so it does not stay in the way"); the camera must be centred on each room, zoomed so that only what matters is seen, and
  the previous room closes for ever.
- **`prueba_aplastador.json` is edited by hand by the user.** Its generator was deleted so that it cannot overwrite it. In its
  room 3 the way out is a hole one tile high at half height: a running crouched jump from the last ~18 px of the platform
  (`salida_3`); `level_solve` does not find it, so its battery line stops at column 63.
- The user, 2026-12-24: the reset restores ONLY the room, with a transition; the Crusher is launched by an Activator.
- UP and not touch: nobody resets a room by jumping onto the button.
- Objects are created again instead of repaired: `resetToHome` left routes and waits behind.
- A room is reset, not the attempt: dying keeps the room as it was, so a near miss does not cost the preparation.
- The review before release (2026-12-24) found that the reset left the Echo Bell's state on the level and that it swapped a
  living boss for a new one its zone did not know (the arena never opened again): hence `onRoomReset` and `Rooms.locked`.
- **To be judged by the user** (nobody has played it yet): the 0.2 s push, the charge speed, whether the arrow is
  understood, the looks, the sounds (not listened to), the UP prompt on a phone; and of step 2, the Gummy's pace, whether
  waiting for it is boring, and room 2's idea of losing one on purpose. Of step 3: whether the ten rooms are fun and clear, their
  order of difficulty, the par times, whether the fake wall of the Quarry is fair.
- The review of step 3 (2026-12-24) found two faults that every test had missed, because each room was tested in a new level and
  always stopping on the plate: the Crushers with no Activator obeyed the one of room 1 (three rooms arrived already spoiled), and
  a plate crossed without stopping left its door open and inverted (three rooms could be skipped by walking).
- **A box does not leave its room (the user, 2026-12-24)**: the small one of the Line's room 2 could be carried to rooms 4 and 5 to
  hold a plate. Crossing the edge, in the hands, thrown or pushed, it breaks and comes back at its place, the same as outside
  the level (hook `onLeaveRoom`, called by `Rooms.step`; only the boxes have it: a bomb or a key could need it one day).
- **The prize (the user, 2026-12-24):** puzzle pieces, one per level, that make a picture in the Collection.
- **The two Fortress levels, played by the user (2026-12-25): "quite good".** They stay on island 4 and will be made longer with the new objects;
  the Meadow gets an easier pair of its own ([design](../design/puzzle-rooms-meadow.md)).
- **The explosion could not be heard (the user, 2026-12-25):** volume depended on the distance to the player, and a room is seen whole: the walls
  of the Press broke at 4-16 %. Now the camera decides ([sound](../audio/sound.md#distance-attenuation)). `crusher_boom` and `crusher_slam` were also
  almost only bass, which a laptop does not play: remade with a crack in the middle range (+11 dB above 350 Hz), measured, not listened to.
- **A cracked ceiling could be jumped through without breaking it (found by `level_solve`, 2026-12-25; also in the Press's room 4, released):** a one-way
  platform picks up feet that end just below its face, and with one row up to the ceiling the head (the player is 75 px tall) went into the
  wall, which pushed them out on top. Now a platform does not pick anybody up where the head does not fit (`headFits`, `PlayerCollision.lua`).
- **The tree house first opened on the left (review before 0.6.67):** a double jump from the star perch, holding right, ended the level by
  accident (75 of 612 jumps in `casita`). Turned round: 0 of 612. A secret exit must not lie on the way forward.
- **The background jumped after the last room (the user, 2026-12-25):** "on reaching the end of the level the background glitches and suddenly
  repositions itself". The room camera draws on a canvas larger than the screen and the sky was laid out from the canvas size, so letting go of that
  camera moved it in one frame (12 % of the screen in the Pen). Now it is laid out from what is SEEN (`Sky.view`, set by `RoomView:with`). Test: `fondo`.
- **Room 4 of the Ruins could be left without the launcher (review before 0.6.70):** with the two Crushers placed so that their paths crossed, the first stopped the second for good
  beside the hole, broke the ceiling and vanished: a step up to the exit (about ten deliberate moves). Now the second waits and goes on (`cruce_ruinas`). The same review found
  crabs that walk on walls climbing the grate.
- **The Meadow's two levels, played by the user (2026-12-25): "all good".** The Coast's two and the Jungle's two, the same day: "all good".
- **The corner block and the longer Fortress (the user, 2026-12-25):** place corners so that a launched Crusher turns at each one and reaches its goal, after
  building the path. New rooms only at the end: nothing already played moves. The user approved the design and forgetting the two best times.
- **Judged by the user in general ("all good", 2026-12-25), with no word on these details:** whether Press 7 has too many steps, whether it is clear that the box
  waits on the belt, the Gummy marching on the spot, the look of the corner block and its sound (not listened to).
- **Press 7, played by the user (2026-12-25, 0.6.71):** "I do not understand what I have to do": they understood the horizontal Crusher, not what the other was for, since
  Crushers explode when they break a wall. And "there are other, easier ways": hit once to open the floor, lower the horizontal Crusher through the hole by hand
  and hit again. They asked for a penalty or for the other ways to be IMPOSSIBLE, without making the right one too obvious. In 0.6.72 the sign says that each
  Crusher breaks only one wall, and a plate that works once replaces the Activator. Played by the user the same day: "all good".
- **The Mountains (the user, 2026-12-25): design approved with the ten rooms drawn.** Three ways were offered; twins in BOTH levels won over "twins only in the Crusher level". The rooms were
  solved first in a throwaway copy with the real player and searched exhaustively by a small program: without its idea there is no way out in 9 of the 10 (Glacier 5 has two much longer ones).
- **Two shortcuts found by the independent review, before the release:** Glacier 2 and 5 could be crossed without the brother with a late double jump from the top of yours (and 2 even from the
  floor on screens above 75 Hz), because the search used "4 tiles running". Fixed: in 2, a rock hangs down to three tiles from the floor before the crevasse, which is now 8 wide, and the two start level;
  in 5, a rock on the brother's right. The eight older puzzle levels have no gap used as a barrier.
- **To be judged by the user (0.6.73):** whether it is clear who is whose brother, Glacier 4 and 5 (a good challenge or too many steps), whether the old cable car is too hidden, the
  looks, and the shiver (`twinStuck`, not listened to).
- **The Frozen Coast (the user, 2026-12-25): design approved with the ten rooms drawn and played in a throwaway copy.** Three ways were offered: magnets bolted to the wall and switched by Activators won over
  a magnet you push and one you carry, with which any Crusher could be taken anywhere.
- **Found while building it:** a pulled Crusher closed the gap to a wall little by little, and whoever jumped in at the last moment counted as crushed; after a launch the magnet pulled it back with no
  warning. Both fixed in the base.
- **Found by the independent review, before the release:** in Shipyard 1 the most natural first try (call it, launch it) cost 1 of the 3 health, and so did lowering it too far in Shipyard 5: the launching
  Activator and the ledges moved (above). Two Crushers called in a row: the one behind stopped and set off again at every tile at 20, 30, 90 and 120 FPS. It found no way to skip a room's idea.
- Older, fixed in 0.6.77: standing up under a solid object in a corner cost a life (`roofOver`).
- **The Frozen Coast played by the user (2026-12-25): "all good".** What had been left for them to judge (0.6.74): whether it is clear which magnets are on and what each one calls, whether the merry-go-round (Shipyard 4) is a good challenge or too much, whether the ferry is fun
  to ride, whether the hollow iceberg is too hidden, the looks, and the four sounds (not listened to).
- **The Caves (the user, 2026-12-25): design approved with the eleven rooms drawn and played in a throwaway copy.** Three ways were offered; the rehearsal won over the bell of the Echo Temple as it
  was (what you pushed stays pushed, so it becomes a free trip home) and over two echoes at once (kept for the Final).
- **Found while building it:** the echo launched the Crusher under the player who was riding it (Belfry 6, solved the right way) and it cost a heart: whoever stands on it is not hurt any more. And against
  the cave the echo could not be seen, only its face: it has a silhouette of light.
- **Found by the independent review, before the release:** Caving 2, 4 and 5 had places with no way back and no button in reach (three more buttons); in Belfry 5, solved as intended, the Crusher brushed the
  head of whoever waited by the exit and cost a heart (`GRAZE`); and a bell ringing with the player exactly on the border (1 px) took them back with both rooms closed (`ensayo_borde`). It found no way to
  pass any of the eleven rooms without the echo.
- **To be judged by the user (0.6.75):** whether it is clear that a rehearsal does not count and that the echo does not wait for you, whether Belfry 5 and Caving 4 and 5 are a good challenge or too much,
  whether the steps under the Gust are too hidden, and the looks of the hung bell, the belfry and the blue echo.
- **The magnets, reworked (the user, 2026-12-25, from the beta testers):** "they make no sense: Crushers keep moving with the magnet off, stop out of nowhere with it on, sometimes stop when they hit
  you". Measured: up to 16.4 tiles after switching off; it stopped 2 to 42 px before a player, and for as long as anybody stood ONE ROW BELOW, for 11 px of antennae. All three were rules on purpose
  ("once it sets off it arrives", "you are the stop"). **Rejected with that: a rule that has to be explained.** The user chose the real magnet (on pulls, off lets go) over an express trip with the
  switch locked, and over patching "you are the stop". With it the old merry-go-round opened in 3 hits and Stowaway 2 in 2, so six rooms were redrawn or retouched.
- **Found while building it:** a player squeezed between a Crusher and a wall came out on the other side of it: whoever brushed a body by less than half a pixel and could not move away from it was
  stuck to its far side (`PlayerCollision`). Rubbing against something you are leaving is not a collision any more.
- **Found by the independent review, before the release:** in Shipyard 5 a sensible first try cost a heart (lowering it one tile, launching, and finishing by hand next to the button), and getting off the
  ferry on the exit side left you shut in; in Shipyard 1 it could be pushed behind `B`. In the rule, none of them in a room: jumping in a corner under a parked Crusher crushed you; a lever that
  switched the magnet that was pressing you did not turn it round; coming down on somebody next to a wall it pressed forever at some frame rates; and at 20 FPS a rising one could squash you against
  the ceiling (`iman_rincon`, `iman_palanca`). About 9,200 random rooms: no Crusher off its cell, no two in one. It found no way past a room's idea.
- **To be judged by the user (0.6.76):** whether the crane feels good (the gentle start, the speed), whether Shipyard 4 is a good challenge or fiddly, whether the pit magnet of Shipyard 5 is noticed in
  time, the straining face, and its sound (`crusherStrain`, not listened to).
- **The magnets rework played by the user (2026-12-26): "all good".**
