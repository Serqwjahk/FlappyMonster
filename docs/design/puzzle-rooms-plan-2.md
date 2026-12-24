# Puzzle rooms, step 2: the waiting Gummy and its objects — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans
> to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** a test level with three rooms where the player prepares a path, releases a Gummy that never stops walking, and
the way out opens when it reaches its burrow.

**Architecture:** plates and burrows become SOURCES: a cell that is on or off, read by everything that today reads an
ON/OFF Activator (`Level:sourceOn`). The Gummy is its own type with its own step, because the normal one pauses, turns
round and bounces off walls. The pop block keeps its object in reserve, like the dispenser. Rooms, reset and the generic hooks
`onRoomReset` and `onHeadBump` come from step 1 and do not change.

**Tech Stack:** LÖVE 11 / LuaJIT; Python 3 + Pillow / numpy for assets; tests only through `tools/tests/run.sh`.

**Spec:** [puzzle-rooms.md](puzzle-rooms.md) §§ 6, 7, 9 (step 2) and 10. What exists: [step 1](../gameplay/puzzle-rooms.md).

## Global Constraints

- Simulation never touches `love.graphics`, the real `Input` or the real `Sound` outside render functions.
- Puzzle levels are single player (`"modes": []`). With `level.canBreak == false` none of the new objects acts by itself.
- Gummy: walks at 140 px/s (the player, 240); same pace in every difficulty (`pace = false`). An upward trampoline sends it
  220 px/s the way it was going.
- Its explosion hurts nobody and breaks nothing. Only the Gummy goes back; what was prepared stays.
- The exit of a room is opened by its final burrow, never by a plate.
- Images and sounds are files; 16 px per tile at ×4, few flat colours. Do not touch the art of the normal Gummy.
- Player texts in `translations.csv` (every language of the file). Editor labels in Spanish. Comments and commits in Spanish.
- `Protocol.VERSION` 205 → 206, `version.txt` 0.6.61 → 0.6.62 (only in Task 6; if master moved, the next free ones).
- Commits: `git -c core.fileMode=false`, only the files of the task, with the session's `Co-Authored-By` line.

## Review Focus

1. The Activator is hit while the Gummy walks, flies or explodes → nothing, and that hit is not saved for later (Task 2, `soltar`).
2. Two things on a `hold` plate and one leaves, dies or is picked up → still pressed until the last one goes (Task 1, `placa`).
3. Room reset with the Gummy walking or flying, plates pressed and the burrow solved → everything as at the start, exit
   closed, and the next room untouched (Task 4, `restaura_2`).
4. A pop block is hit with the player, a box or the Gummy on top → it refuses with a dull sound; nobody ends up inside (Task 3, `ocupado`).
5. At 20 FPS → the same plates, turns, landing cells and explosions as at 60 (Task 4, `lento_2`).

## Files

| File | Role |
|---|---|
| Create `mechanisms/plate.lua`, `mechanisms/burrow.lua` | the two sources |
| Create `mechanisms/trailgummy.lua` | the Gummy that waits |
| Create `mechanisms/popblock.lua`, `mechanisms/turnarrow.lua`, `traps/popspikes.lua` | the objects of its path |
| Create `make_trailgummy.py` (in `tools/art/world/`), `trailgummy.py` (in `tools/sounds/`) | assets of all six |
| Create `prueba_gummy_camino.py` (in `tools/levelgen/`), `prueba_gummy_camino.json` (in `assets/levels/`) | the test level |
| Modify `Level.lua`, `LevelTiles.lua`, `mechanisms/door.lua` | sources |
| Modify `base/Entity.lua` (`sweepAhead`) | generic hook `onSwept` |
| Modify `Entities.lua` (`TYPES`), `assets/sounds/index.json`, `translations.csv` (`enemy.<type>`) | catalogs |
| Modify `src/editor/Editor{Model,Canvas,Inspector,Selection}.lua` | sources in the editor |
| Modify `tools/tests/puzzle_rules`, `editor_open`, `level_solve`, `battery.txt` | tests |

(`mechanisms/` and `traps/` are inside `src/world/entities/types/`.)

---

### Task 0: what the user asked for after playing step 1 (2026-12-24)

**Files:** `crusher.lua`, `Rooms.lua`, `door.lua`, `AdventureState.lua`, `WinCelebration.lua`; create `RoomView.lua` (in `src/ui/`); the
solutions in `puzzle_rules` and `battery.txt`. `prueba_aplastador.json` is the USER'S from now on: its generator is deleted.

**Produces**
- `Rooms.step` closes the previous room; `level.roomNow` = the last room every player was completely inside of; `room.closed`.
- `Door:shutForever()`: solid at once, the leaf falls in 0.25 s, nothing opens it again.
- `RoomView.new()`: `update(dt, level, pa, o)`, `active()`, `with(fn, ...)`, `push()`, `pop()`, `point(x, y)`, `corner()`, `drawBars()`.

**Decisions**
- **Push only at floor level:** `Crusher:pushBy` counts only when the player's feet are within 4 px of the Crusher's bottom. One tile
  higher it is a wall.
- **It explodes** in the same step it breaks a cracked wall (not breakable blocks): gone, no longer solid, hurts nobody. The reset brings
  it back.
- **One-way rooms:** when every live player's whole box is inside a room other than `roomNow`, `roomNow` closes for good: each open cell of
  its border whose outer neighbour is open gets a gate (a Door already there is shut instead). The gate is solid at once, so nobody can
  slip back. Touching the next room and going back closes nothing.
- **Room camera:** the player's room, centred, scaled so that it fits whole (between ×0.5 and ×1.5), black outside it; the shut gate next to
  it stays in view. A room that does not fit at ×0.5 is followed inside its borders. Changing rooms glides 0.6 s. The camera of a sign comes
  closer (×1) without leaving the room. Drawing only: the simulation never reads it.

- [ ] **Step 1: failing tests** `lado_altura`, `explota`, `cierra`, `cierra_puerta`, `camara`, `camara_enorme`; `solucion_*` and `estropeado` on
  the user's level. **Step 2:** run → FAIL. **Step 3:** implement. **Step 4:** `run.sh batch "puzzle_rules" "door_rules" "mechanics"
  "showcase_rules"` and the two `level_solve` lines → OK; look at a capture of each room. **Step 5:** docs, commit.

### Task 1: sources and the pressure plate

**Files:** `Level.lua`, `LevelTiles.lua`, `door.lua`, `Entities.lua`; create `plate.lua`, and the asset scripts with the plate only.

**Produces**
- Type field `source = true` (documented in `EntityTypes.lua`): its cell can be the origin of `links` and `blockLinks`.
- `level.sources[row * 65536 + col] = boolean`, all `false` at load, one per placement of a `source` type.
- `Level:isSource(c, r) → boolean` (an ON/OFF Activator or a key of `sources`); `Level:sourceOn(c, r) → boolean`.
- `Level:setSource(c, r, on, show)`: does nothing if it is already so; stores it, calls `updateSwitchBlocks()` and, with
  `show` and `on`, adds the cell to `toggleLog` (the camera shows what it moved, if that has `reveal`).
- Type `plate`, label `Placa de presión`, Mecanismos; prop `mode` = `hold` (default, "Mientras la pisen") | `latch` ("Se queda pulsada").

**Decisions**
- `Level:signal`, `Door:lit`, `updateSwitchBlocks` and the check in `initSwitchBlocks` use `sourceOn` / `isSource`. An
  UNLINKED ON/OFF Block still takes the nearest Activator, never a plate or a burrow.
- The plate is placed in the empty cell ABOVE the floor. Not solid. Pressed by whatever has its feet in the bottom 12 px of the
  cell and overlaps its middle 48 px: a live player, or a live entity that is not a ghost, carried, flying or a boss; plus a
  Crusher at rest whose cell (`cc`, `cr`) is this one.
- `hold` releases 0.1 s after the last one leaves (a small hop does not flicker). Pressing sounds `platePress`, releasing
  `plateRelease`; both emit the particles of an Activator (`Particles.signal`). `show` only if a player pressed it.
- `onRoomReset(level)`: `setSource(col, row, false)`.

- [ ] **Step 1: failing tests** in `puzzle_rules`
  - `placa`: `hold` linked to a door with `stay = false`: the player steps on it → `signal` true and the door opens; leaves → false
    after 0.1 s. A box and the player on it, the player leaves → still true; the box is picked up → false.
  - `placa_quien`: a Gummy, a small box and a Crusher at rest press it; a flying enemy and a Crusher sliding past do not.
  - `placa_fija`: `latch` → true forever; `Rooms.reset` → false and the linked door closed.
  - `placa_bloques`: an ON Block with `blockLinks` from a plate is solid only while pressed; an unlinked one, with a plate
    closer than its Activator, still obeys the Activator.
- [ ] **Step 2:** `tools/tests/run.sh puzzle_rules` → FAIL (unknown type `plate`).
- [ ] **Step 3:** implement; `plate/plate-Sheet.png` (2 frames of 16×16: up, pressed) in `assets/images/mechanisms/`.
- [ ] **Step 4:** `run.sh batch "puzzle_rules" "door_rules" "mechanics" "showcase_rules"` → OK. **Step 5:** commit.

### Task 2: the Gummy that waits, and its burrows

**Files:** create `trailgummy.lua`, `burrow.lua`; modify `Entity.lua`, `Entities.lua`, the asset scripts.
**Consumes:** `Level:setSource`, `Level:signal`.

**Produces**
- Type `trailgummy`, label `Gummy del camino`, Mecanismos, `activatable`, `needsLink = true`, `pace = false`; prop `dir` = `right`
  (default) | `left`. It draws its own burrow at the cell where it was placed.
- States: `'hidden' → 'wait' → 'walk' → 'boom' → 'wait'`, and `'home'` on arriving. `self.dir` (1 | -1) is the only truth
  about where it goes: `moveAndCollide` flips `vx` and `facing` when it hits something.
- `TrailGummy:boom()`; `TrailGummy.WALK_V = 140`, `LAUNCH_V = 220`, `BOOM_T = 0.8`.
- Type `burrow`, label `Madriguera final`, Mecanismos, `source = true`; `Burrow:arrive(gummy, level)`.
- Generic hook `onSwept(by)`: `Entity:sweepAhead` calls it, once per sweep, instead of the knock.

**Decisions**
- `hidden`: only its burrow is seen, until a player first enters its room; then it pops out in 0.4 s. This is how it "comes out
  of the burrow of the next room" without tying two rooms together. Outside a room it starts in `'wait'`.
- Released when `level:signal(id)` CHANGES while in `'wait'`. `lastSig` is refreshed in every state, so a hit made while
  walking is lost.
- One step, in this order: gravity and `moveAndCollide` with `vx = dir × 140` (`× 220` from a launch until landing);
  arrival; arrow (Task 4); then the checks for `boom`. It falls off edges and goes on. No route limits (`freeOfRoute`).
- **Trampolines:** an upward one launches it also when it walks into its SIDE (override of `touchBody`), because on a flat path
  the pad stands 36 px above the floor. Only if it can launch now; if not, it is a wall. It does not keep the base's 4 s
  wait for the same trampoline. Side trampolines set `dir`.
- **Explodes** when: something solid stops it sideways, on the ground or in the air; its box touches spikes (`spikesAt`) or a
  live entity of category Enemigos; its feet are in lava; it leaves the level; `onSwept` (a charging Crusher); `onBlastHit`. A
  ceiling only cuts its rise.
- `boom`: `enemy_burst` particles and `trailBoom`, invisible for 0.8 s, then back in its burrow in `'wait'`. It never goes through
  `dieBurst`, so it does not count as a kill.
- Player: `interact` returns nil; `canBeKnocked`, `canBeStomped`, `canFreeze`, `canBeEaten` false (a ground pound next to it does
  nothing). `isObstacle` true, so nothing is pushed or reappears on top of it; in `hidden`, `boom` and `home` it is a ghost.
- **Arrival:** its centre is inside the burrow's cell and both belong to the same room → `'home'`, the burrow goes to `'solved'`,
  `setSource(col, row, true, true)`, sound `trailHome`. The burrow ignores everybody else.

- [ ] **Step 1: failing tests**
  - `soltar`: 3 s without a signal → same place. A hit → walks. A second hit while walking, flying or exploding → no change, and
    once back it still waits until the next one.
  - `camino`: 5 s on a flat floor → 700 px ± 5, never `'idle'`; falls off a 2-tile step and goes on the same way.
  - `estalla`: one run each against stone, a closed door, a box, a Crusher at rest, spikes, lava, an enemy, a charging Crusher and a
    bomb's blast → `'boom'`; the player beside it keeps its hp and a brick beside it is intact; 0.8 s later it waits in its burrow.
  - `inofensivo`: touched, jumped on and ground-pounded beside → nothing happens to either.
  - `trampolin`: power 1.5 at column 9, gap at columns 10-11 → lands in column 12 and goes on; the same going left → column 6;
    after an explosion, the same trampoline launches it again at once.
  - `llega`: burrow linked to a door → `'solved'`, `'home'`, door open; a player or a normal Gummy on it → nothing; a burrow of
    another room → nothing.
  - `asoma`: with a room, `'hidden'` until the player enters, then `'wait'`.
- [ ] **Step 2:** run → FAIL. **Step 3:** implement. Art in `assets/images/mechanisms/`: `trailgummy/trailgummy-Sheet.png`, 5 frames of
  16×16 (peeking, impatient A and B, walking A and B), told apart from the enemy by an explorer's hat, and
  `trailgummy/burrow-Sheet.png`, 3 frames (start, final, solved). Preview in `~/FlappyMonster_pruebas/gummy_camino/vista_previa.png`.
- [ ] **Step 4:** look at the preview and a capture; `run.sh batch "puzzle_rules" "mechanics"` → OK. **Step 5:** commit.

### Task 3: the pop block

**Files:** create `popblock.lua`; modify `Entities.lua`, the asset scripts.
**Consumes:** `onHeadBump(pa, level)`, `Entity:freeMinion`, `Entity:appearAt`, `Level:boxTaken`.

**Produces:** type `popblock`, label `Bloque sorpresa`, Mecanismos, one solid tile; props `item` = `trampoline` (default) | `box` |
`smallbox` | `bombobject`, and `power` (1.5; only for the trampoline). `summons` = one object, with key `pop<col>,<row>`.

**Decisions**
- A head bump with its object in reserve and the cell above free (`collisionAt` and `boxTaken`) → the object appears there, standing on
  the block; sound `popOut`. Occupied → `crusherStuck` and the 0.25 s shake.
- With its trampoline out: another bump puts it back in reserve (`popIn`), unless something is on it. A box or bomb is
  taken away by the player: a bump does nothing until it is destroyed; then the block gives another. No bomb → no dead end.
- A ground pound on top does nothing. The block never breaks, not even with a bomb or a Crusher.

- [ ] **Step 1: failing tests**
  - `sorpresa`: the real player bumps it → a `trampoline` in the cell above, solid and launching the player; again → gone; again → out.
  - `sorpresa_caja`: `box`: out; a second bump → still one; destroyed → a bump gives another.
  - `ocupado`: with a second player, a box or the Gummy above, and with stone above → nothing appears; with the player on the
    trampoline, the bump does not put it away.
- [ ] **Step 2:** run → FAIL. **Step 3:** implement; `popblock-Sheet.png`, 2 frames (full, empty). **Step 4:** run → OK. **Step 5:** commit.

### Task 4: the arrow, the retractable spikes, and everything under a reset

**Files:** create `turnarrow.lua`, `popspikes.lua`; modify `trailgummy.lua`, `Entities.lua`, the asset scripts.

**Produces**
- Type `turnarrow`, label `Flecha`, Mecanismos, `activatable`; prop `dir` = `right` | `left`. `Arrow:dirNow(level) → 1 | -1`: `dir`, and the
  opposite while its signal is ON.
- Type `popspikes`, label `Pinchos retráctiles`, Trampas, `activatable`, `needsLink = true`; props `out` (true: out while its signal is
  OFF) and `dir` = `up` (default) | `down`. States `'in' | 'rise' | 'out'`.

**Decisions**
- Both are placed in the empty cell next to the floor (or ceiling) and are not solid. Both follow the signal itself, not its changes:
  nothing to remember, nothing to restore.
- Arrow: when the Gummy is on the ground and its centre reaches or crosses the arrow's centre in this step, `dir = dirNow`. Its
  centre is placed on the arrow's, so the turn is the same at any FPS. The player and enemies ignore it.
- Spikes: going out takes 0.25 s of `'rise'` (tips showing, harmless), going in is instant. Out, they hurt the player like the
  level's spikes (`getHazardBoxes` with `Level._spikeHitbox`, look of `SpikeSkins`) and count as `spikeWall` for entities.

- [ ] **Step 1: failing tests**
  - `flecha`: turns the Gummy in both directions, one tile before a wall too; its Activator hit → it points the other way; a normal
    Gummy walks over it.
  - `pinchos`: out → the player loses 1 and the Gummy explodes; signal ON → both pass; OFF again → harmless for 0.25 s, then not.
  - `restaura_2`: room 1 with the six types, all used, and a reset with the Gummy walking, flying, exploding and home → each
    object equal to a freshly created one, `sources` false, exit door closed, one reserve object per pop block. Room 2, used in the
    same way, does not change.
  - `lento_2`: `trampolin`, `flecha` and `llega` at 1/20 s → the same cells.
- [ ] **Step 2:** run → FAIL. **Step 3:** implement; `arrow-Sheet.png` and `popspikes-Sheet.png` (base plate). **Step 4:** run → OK. **Step 5:** commit.

### Task 5: sources in the editor

**Files:** `EditorModel.lua`, `EditorCanvas.lua`, `EditorInspector.lua`, `EditorSelection.lua`, `tools/tests/editor_open/main.lua` (`ROOMS=1`).

**Produces:** `Model:isSource(c, r)` (`isSwitch`, or an entity whose type has `source` in that cell); `Sel.source() → { c, r } | nil`.

**Decisions**
- Conectar starts from a source as from an Activator. Its inspector shows the same list of connected objects.
- `links` and `blockLinks` are kept by CELL: moving, copying, deleting, undoing or growing the level takes a source's connections with
  it, as with an Activator. Painting a block over its cell does not delete them.
- `blockSource` (nearest) keeps looking only at Activators, like the game.
- The warning "Conexión entre salas" and the pruning on opening a level accept sources. New warnings, exact texts:
  - error `Dos activadores en la casilla (c,r)`
  - warn `Placa de presión (c,r): no mueve nada (herramienta Conectar, K)`, and the same for `Madriguera final`
  - warn `Gummy del camino (c,r) fuera de toda sala: no se podrá reiniciar`
  - warn `La sala #N tiene un Gummy del camino y ninguna madriguera final`

- [ ] **Step 1: failing test** `fuentes`: with the real mouse, connect a plate to a door and to an ON Block; save and open → identical;
  move it, duplicate it with its door, undo, delete it → its connections follow; each warning in its own case and in no other.
- [ ] **Step 2:** run → FAIL. **Step 3:** implement. **Step 4:** `run.sh batch "editor_open ROOMS=1" "editor_open LINKS=1" "editor_open EDIT=1"
  "editor_open"` → OK; look at the capture. **Step 5:** commit.

### Task 6: the test level, docs and release

**Files:** the generator, the level, `Worlds.lua` (`MEMBERS.prueba_gummy_camino = 'fortaleza'`), `level_solve/main.lua`, docs, versions.

**The level:** 76 × 13, `background: fortress`, `modes: []`, name `Prueba: el Gummy del camino` / `Test: the trail Gummy`. Two corridors: the
Gummy's above (rows 2-7) and the player's below (rows 9-11). Row 1 ceiling, row 8 the floor between them, rows 12-13 ground, columns 1
and 76 wall, columns 22, 46 and 70 stone in rows 2-8, columns 71-75 stone in rows 2-8. Pop blocks replace their stone of row 8.
Doors are 1 × 3 with `stay`. Activators start OFF. The player starts at (3, 11); the goal is column 74, rows 9-11.

| | Room 1, columns 1-22 | Room 2, columns 23-46 | Room 3, columns 47-70 |
|---|---|---|---|
| Teaches | prepare, then release | lose a Gummy to open your own way | arrow, going back, and one thing to do in time |
| Entry · reset | (3, 11) · (2, 11) | (25, 11) · (24, 11) | (49, 11) · (48, 11) |
| Gummy → burrow | right (3, 7) → (19, 7) | right (25, 7) → (44, 7) | right (49, 7) → (53, 5) |
| Releases it | Activator (5, 9) | Activator (27, 9) | Activator (51, 9) |
| Pop block, trampoline 1.5 | (9, 8) | (36, 8) | (65, 8) |
| Path | gap in row 8, columns 10-11 | gap, columns 37-38; spikes (42, 7) | shelf: stone in row 6, columns 52-63; arrow right (69, 7); spikes (57, 5) |
| Gates | none | plate `latch` (30, 7) → door (33, 11); Activator (40, 9) → the spikes | Activator (62, 9) → the arrow; plate `hold` (57, 11) → the spikes |
| Exit door, by the burrow | (22, 11) | (46, 11) | (70, 11) |
| Solution | bump (9, 8), release | release (it explodes, the door is open); bump (36, 8), hit (40, 9), go back, release | bump (65, 8), hit (62, 9), release, stand on (57, 11) until it has passed |

Worked out with the real jump (gravity 1600, power 1.5, 220 px/s): 1.1 s in the air, 257 px high, landing 3 columns ahead. In room 3 the
second jump, to the left, passes the shelf's edge 210 px above the floor (the shelf is at 128) and lands in column 63.

One important sign per room (`puzzle.trail_1` … `puzzle.trail_3`), 4 cells after the entry, that looks at the final burrow and does not
give the solution.

- [ ] **Step 1: failing tests**
  - `gummy_1` … `gummy_3`: the row *Solution* with real input (as `solucion_*`: the player may be placed on a cell where one can
    stand) → burrow `'solved'`, exit door open. Room 3 without standing on the plate → it explodes.
  - `gummy_directo`: in each room, released without preparing anything → it explodes and the exit stays closed; reset; the
    solution works.
  - Two `level_solve` lines in the battery: `EXPECT=no` with the doors closed, and `DOORS=all` → the goal is reached. `level_solve` must
    count pop blocks as solid and skip trampolines in reserve.
- [ ] **Step 2:** run → FAIL. **Step 3:** write the generator and the level. If a cell turns out unreachable, change the level, never the
  physics of the player or the Gummy, and correct this table. **Step 4:** run → OK; look at a capture of each room.
- [ ] **Step 5: docs.** `docs/gameplay/puzzle-rooms.md` (the Gummy, sources, the four objects), traps-and-mechanisms, level-format
  (`links` from sources), editor, showcase, generator-and-solver, netcode (v206), generators, tests README; spec § 9 step 2 → built;
  `run.sh docs_reference`.
- [ ] **Step 6:** `run.sh project_check` → OK; `run.sh all` → `TODO OK`, with no `FALLA` line in its output.
- [ ] **Step 7:** versions (check that `version.txt` is not empty), commit, `git fetch`, push, `tools/deploy_server.sh`; report the version
  and commit it prints.
- [ ] **Step 8: hand-off.** To be judged by the user: the Gummy's pace, whether waiting for it is boring, room 2's idea of losing one on
  purpose, the looks, the sounds (not listened to). How to open it: Free Play, "Prueba: el Gummy del camino".
