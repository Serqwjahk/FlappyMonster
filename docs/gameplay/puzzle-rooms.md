# Puzzle rooms: the Crusher and the room reset

Levels made of ROOMS that are solved by placing objects and setting them off. Each room can be put back as it was at the
start without touching the others. Single player only. Design, with what is still to come (the waiting Gummy, plates, the
secret levels): [puzzle-rooms](../design/puzzle-rooms.md). This page describes what is built (step 1, 0.6.61).

To play it: Free Play → "Prueba: el Aplastador" / "Test: the Crusher" (`assets/levels/prueba_aplastador.json`).

## Files

| File | Role |
|---|---|
| `src/world/systems/Rooms.lua` | the rooms: data, who is in which, what they were like at the start, the reset. No drawing, no sound |
| `src/world/entities/types/mechanisms/crusher.lua` | the Crusher (`crusher`, "Aplastador") |
| `src/world/entities/types/mechanisms/roomreset.lua` | the reset button (`roomreset`, "Botón de reinicio") |
| `src/world/entities/types/mechanisms/crackwall.lua` | the cracked wall with `breakBy = ram` ([traps-and-mechanisms](../entities/traps-and-mechanisms.md#cracked-wall-in-adventure-crackwall-breakby--ram-05323)) |
| `src/states/adventure/AdventureState.lua` | `canResetRoom`, `resetRoom`: UP at the button, the pause option, the transition |
| `src/ui/RoomView.lua` | the camera of a room: the whole room, centred and scaled |
| `src/ui/RoomWipe.lua` | the transition: two walls of Crushers close over the screen (0.4 s), the room is restored behind them (0.2 s), they open (0.4 s) |
| `src/player/PlayerCollision.lua` | generic hook `onHeadBump(pa, level)`: a solid body is told that a player bumped it from below |
| `tools/art/world/make_crusher.py` · `tools/sounds/crusher.py` | art (Crusher, button, transition) and sounds |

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
  editor. Drawing only: the scene goes to its own canvas, one size per level, with `WINDOW_W/H` swapped while it is drawn.
- **The reset** (`Rooms.reset`): every cell goes back to its value at the start and every object placed in the room is
  CREATED AGAIN from its placement, so nothing old is left (routes, waits, what it carried). An object belongs to the room
  it was PLACED in, wherever it is now: a box carried to the next room comes back. What was born during the game inside the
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
| Walking against its side for 0.2 s, on the ground AT ITS LEVEL | one tile sideways; keep pushing for one more every time. One tile higher than the player's floor it is a wall |
| Its Activator changes (ON or OFF) | angry 0.4 s, then charges at 900 px/s towards its arrow |

- **Pushed**, it crosses one-way platforms; it is stopped by anything solid, another Crusher, the edge of its room, and a
  player or an enemy standing in that cell. If it does not fit it shakes and thuds.
- **Charging**, it breaks breakable blocks (not blast-only rock) and goes on until something solid stops it. When it breaks a
  cracked wall (`Entity:ramInto`) it EXPLODES (`burst`): it hurts nobody, breaks nothing else and leaves the way free. It is not solid: it takes 1 from each player it touches, once, and flings enemies.
- **It never crushes anybody:** if it stops on top of a player it waits (state `settle`), not solid, until they leave.
- Two under the same feet or over the same head: only the one under the player's centre moves.
- **It takes up its cell** although it is flagged `flying` (`takesCell`): a broken box or thin ice does not come back inside
  it, it waits until the Crusher moves away (`Level:boxTaken`).
- States: `rest` → `slide` → `rest`; `rest` → `angry` → `charge` → `settle` → `rest`, or `charge` → `burst` (gone until the reset). Props: `dir`, `id` (links, tool Conectar).

## Server / online

These levels are not offered online: `modes: []`. The reset only exists in single player. The new types raise
`Protocol.VERSION` to 205 anyway (a level list is shared); on an online client the Crusher does not move by itself
(`level.canBreak`).

## How to make a puzzle level

1. Editor → Mecanismos → **Sala de puzle**: drag (a click = one screen). Drag the arrow to move its entry.
2. Put a **Botón de reinicio** inside, next to the entry, and the Crushers with their Activators (tool Conectar).
3. Cracked walls with "Se rompe con" = Embestida, `rows` × `cols` tiles.
4. Look at Avisos: overlapping rooms, a bad entry, a room without a button, a Crusher or a button outside every room, a
   connection from one room to another (also an ON/OFF block left unlinked, which obeys the nearest Activator), a boss or
   flood inside.
5. Write the solution as a test. `tools/tests/puzzle_rules` has one per room of the test level (`SOLUTION`), run with a real
   player. `level_solve` does not move objects: `EXPECT=no` proves there is no way round, `RAM=1 CRUSHERS=no` (or `=col,row;…`,
   where each one ends) that the solved rooms can be crossed.

## Tests

`tools/tests/run.sh puzzle_rules` (rules, reset, button, pause, the three solutions) · `editor_open ROOMS=1` · the two
`level_solve` lines of `tools/tests/battery.txt`.

## Decisions and history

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
  understood, the looks, the sounds (not listened to), the UP prompt on a phone. The prize for the secret levels is open.
